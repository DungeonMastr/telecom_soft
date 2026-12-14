import subprocess
import re
import json
import time
import os
from pathlib import Path

BASE = Path(__file__).resolve().parent
METRICS = BASE / "metrics" / "telecom_b.prom"

def run(args, timeout=20):
    try:
        p = subprocess.run(
            args, capture_output=True,
            text=True, timeout=timeout
        )
        return p.stdout
    except Exception as e:
        print(e, flush=True)
        return ""

def ue(args, timeout=20):
    return run(["nsenter", "-t", UE_PID, "-n"] + args, timeout)

UE_PID = run(["docker", "inspect", "-f", "{{.State.Pid}}", "nr_ue"]).strip()
GNB_PID = run(["docker", "inspect", "-f", "{{.State.Pid}}", "nr_gnb"]).strip()
UPF_PID = run(["docker", "inspect", "-f", "{{.State.Pid}}", "upf"]).strip()
assert all(x.isdigit() and int(x)>0 for x in (UE_PID,GNB_PID,UPF_PID))
METRICS.parent.mkdir(exist_ok=True)
while True:
    m = {}

    # ICMP measurements
    ping = ue(["ping", "-I", "uesimtun0", "-c", "5", "-i", "0.2",
               "-W", "1", "10.20.6.20"])

    loss = re.search(r"([\d.]+)% packet loss", ping)
    rtt = re.search(
        r"min/avg/max/mdev = ([\d.]+)/([\d.]+)/",
        ping
    )

    m["telecom_b_packet_loss_percent"] = (
        float(loss.group(1)) if loss else float("nan")
    )
    m["telecom_b_rtt_ms"] = (
        float(rtt.group(2)) if rtt else float("nan")
    )

    # HTTP measurements
    http = ue([
        "curl", "--interface", "uesimtun0", "-s", "-o", "/dev/null",
        "--max-time", "5",
        "-w", "%{http_code},%{time_total}",
        "http://10.20.6.20"
    ])

    try:
        status, duration = http.strip().split(",")
        m["telecom_b_http_up"] = int(status == "200")
        m["telecom_b_http_response_ms"] = (
            float(duration) * 1000 if status == "200"
            else float("nan")
        )
    except Exception:
        m["telecom_b_http_up"] = 0
        m["telecom_b_http_response_ms"] = float("nan")

    # TCP measurements
    try:
        tcp = json.loads(ue([
            "iperf3", "-c", "10.20.6.21", "-B", "10.45.0.2",
            "-b", "100M", "-t", "3", "-J"
        ]))

        m["telecom_b_tcp_mbps"] = (
            tcp["end"]["sum_received"]["bits_per_second"] / 1e6
        )
        m["telecom_b_tcp_retransmissions"] = (
            tcp["end"]["sum_sent"]["retransmits"]
        )
    except Exception:
        m["telecom_b_tcp_mbps"] = float("nan")
        m["telecom_b_tcp_retransmissions"] = float("nan")

    # UDP measurements
    try:
        udp = json.loads(ue([
            "iperf3", "-c", "10.20.6.21", "-B", "10.45.0.2",
            "-u", "-b", "30M", "-l", "1200", "-t", "3", "-J"
        ]))

        end = udp["end"]
        result = end.get("sum_received", end.get("sum", {}))

        m["telecom_b_udp_mbps"] = (
            result["bits_per_second"] / 1e6
        )
        m["telecom_b_udp_loss_percent"] = result["lost_percent"]
        m["telecom_b_udp_jitter_ms"] = result["jitter_ms"]

    except Exception:
        m["telecom_b_udp_mbps"] = float("nan")
        m["telecom_b_udp_loss_percent"] = float("nan")
        m["telecom_b_udp_jitter_ms"] = float("nan")

    for label, pid, dev in [("n3", GNB_PID, "eth0"), ("n6", UPF_PID, "eth1")]:
        q = run(["nsenter", "-t", pid, "-n", "tc", "qdisc", "show", "dev", dev])
        m[f"telecom_b_{label}_impairment_active"] = int("netem" in q) if q else float("nan")
    addr = ue(["ip", "-4", "addr", "show", "dev", "uesimtun0"])
    m["telecom_b_ue_tunnel_up"] = int("10.45.0.2/" in addr)

    m["telecom_b_collection_timestamp_seconds"] = time.time()

    # Atomically publish metrics
    tmp = METRICS.with_suffix(".tmp")
    with open(tmp, "w") as f:
        for name, value in m.items():
            f.write(f"# TYPE {name} gauge\n")
            f.write(f"{name} {value}\n")

    os.chmod(tmp, 0o644)
    os.replace(tmp, METRICS)

    print(time.strftime("%H:%M:%S"), m, flush=True)

    time.sleep(5)
