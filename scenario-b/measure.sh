#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

UE_PID=$(docker inspect -f '{{.State.Pid}}' nr_ue)
UPF_PID=$(docker inspect -f '{{.State.Pid}}' upf)
GNB_PID=$(docker inspect -f '{{.State.Pid}}' nr_gnb)

UE_IP=10.45.0.2
HTTP_IP=10.20.6.20
IPERF_IP=10.20.6.21
UPF_IP=172.22.0.8

OUT="results/experiments_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUT"

ue() {
    nsenter -t "$UE_PID" -n "$@"
}

upf() {
    nsenter -t "$UPF_PID" -n "$@"
}

gnb() {
    nsenter -t "$GNB_PID" -n "$@"
}

N3_DEV=$(gnb ip route get "$UPF_IP" |
    awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')

N6_DEV=eth1

if [[ -z "$N3_DEV" ]]; then
    echo "ERROR: N3 interface not found"
    exit 1
fi

cleanup() {
    gnb tc qdisc del dev "$N3_DEV" root 2>/dev/null || true
    upf tc qdisc del dev eth0 root 2>/dev/null || true
    upf tc qdisc del dev "$N6_DEV" root 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

apply_n3() {
    gnb tc qdisc replace dev "$N3_DEV" \
        root handle 1: prio bands 3 \
        priomap 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0

    gnb tc qdisc add dev "$N3_DEV" \
        parent 1:3 handle 30: netem limit 1000 "$@"

    gnb tc filter add dev "$N3_DEV" \
        protocol ip parent 1: prio 1 flower \
        dst_ip "$UPF_IP" ip_proto udp \
        dst_port 2152 classid 1:3
}

apply_n6() {
    upf tc qdisc replace dev "$N6_DEV" \
        root netem limit 1000 "$@"
}

apply_condition() {
    cleanup

    case "$1" in
        baseline|recovery) ;;
        n3_delay) apply_n3 delay 50ms ;;
        n3_loss)  apply_n3 loss 1% ;;
        n3_rate)  apply_n3 rate 20mbit ;;
        n6_delay) apply_n6 delay 50ms ;;
        n6_loss)  apply_n6 loss 1% ;;
        n6_rate)  apply_n6 rate 20mbit ;;
        *) echo "Unknown condition"; exit 1 ;;
    esac
}

save_qdisc() {
    {
        echo "=== N3 ==="
        gnb tc -s qdisc show dev "$N3_DEV"
        gnb tc filter show dev "$N3_DEV"

        echo "=== N6 ==="
        upf tc -s qdisc show dev "$N6_DEV"
    } > "$1"
}

run_test() {
    local condition="$1"
    local repetition="$2"
    local dir="$OUT/$condition/run_$repetition"

    mkdir -p "$dir"
    touch "$dir/errors.log"

    echo "================================"
    echo "Condition: $condition"
    echo "Repetition: $repetition / 3"
    echo "Time: $(date -Is)"
    echo "================================"

    date -Is > "$dir/start_time.txt"

    apply_condition "$condition"
    sleep 3

    save_qdisc "$dir/qdisc_before.txt"

    echo "ICMP test..."

    ue timeout 30 ping -I uesimtun0 \
        -c 20 -i 0.2 "$HTTP_IP" \
        > "$dir/ping.txt" 2>&1 ||
        echo "Ping failed or incomplete" >> "$dir/errors.log"

    sleep 2

    echo "TCP test..."

    ue timeout 40 iperf3 \
        -c "$IPERF_IP" -B "$UE_IP" \
        -t 10 -J \
        > "$dir/tcp.json" 2>> "$dir/errors.log" ||
        echo "TCP test failed" >> "$dir/errors.log"

    sleep 2

    echo "UDP test..."

    ue timeout 40 iperf3 \
        -c "$IPERF_IP" -B "$UE_IP" \
        -u -b 30M -l 1200 -t 10 -J \
        > "$dir/udp.json" 2>> "$dir/errors.log" ||
        echo "UDP test failed" >> "$dir/errors.log"

    sleep 2

    echo "HTTP test..."

    echo "request,status,connect_s,ttfb_s,total_s" \
        > "$dir/http.csv"

    for request in $(seq 1 10); do
        printf '%s,' "$request" >> "$dir/http.csv"

        ue curl --interface uesimtun0 \
            --connect-timeout 5 --max-time 10 \
            -sS -o /dev/null \
            -w '%{http_code},%{time_connect},%{time_starttransfer},%{time_total}\n' \
            "http://$HTTP_IP" \
            >> "$dir/http.csv" 2>> "$dir/errors.log" ||
            echo "HTTP request $request failed" >> "$dir/errors.log"

        sleep 0.2
    done

    save_qdisc "$dir/qdisc_after.txt"

    date -Is > "$dir/end_time.txt"

    cleanup
    sleep 3

    echo "Run finished: $condition / $repetition"
}

echo "N3 interface: $N3_DEV"
echo "N6 interface: $N6_DEV"
echo "Results directory: $OUT"

cleanup

ue ip -4 addr > "$OUT/ue_interfaces.txt"
ue ip route get "$IPERF_IP" from "$UE_IP" \
    > "$OUT/ue_route.txt"

upf ip -4 addr > "$OUT/upf_interfaces.txt"
gnb ip -4 addr > "$OUT/gnb_interfaces.txt"

docker ps > "$OUT/containers.txt"

for condition in \
    baseline \
    n3_delay n3_loss n3_rate \
    n6_delay n6_loss n6_rate \
    recovery
do
    for repetition in 1 2 3
    do
        run_test "$condition" "$repetition"
    done
done

cleanup

echo "Final recovery verification"

ue ping -I uesimtun0 -c 10 "$HTTP_IP" \
    | tee "$OUT/final_recovery.txt"

echo "ALL 24 EXPERIMENTS FINISHED"
echo "Results saved in: $OUT"

