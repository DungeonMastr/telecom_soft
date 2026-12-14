#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")"

UE_PID=$(docker inspect -f '{{.State.Pid}}' nr_ue)
UPF_PID=$(docker inspect -f '{{.State.Pid}}' upf)
GNB_PID=$(docker inspect -f '{{.State.Pid}}' nr_gnb)

N3_DEV=$(nsenter -t "$GNB_PID" -n ip route get 172.22.0.8 |
    awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')

mkdir -p captures results/degraded

CAP1=""
CAP2=""

stop_captures() {
    for pid in "$CAP1" "$CAP2"; do
        if [[ -n "$pid" ]]; then
            kill -INT "$pid" 2>/dev/null || true
            wait "$pid" 2>/dev/null || true
        fi
    done
    CAP1=""
    CAP2=""
}

cleanup() {
    stop_captures
    nsenter -t "$GNB_PID" -n tc qdisc del dev "$N3_DEV" root 2>/dev/null || true
    nsenter -t "$UPF_PID" -n tc qdisc del dev eth1 root 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for CONDITION in n3_loss n6_loss
do
    cleanup

    echo "=== $CONDITION ==="

    if [[ "$CONDITION" == "n3_loss" ]]; then

        nsenter -t "$GNB_PID" -n tc qdisc replace \
            dev "$N3_DEV" root handle 1: prio bands 3 \
            priomap 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0

        nsenter -t "$GNB_PID" -n tc qdisc add \
            dev "$N3_DEV" parent 1:3 handle 30: \
            netem loss 1%

        nsenter -t "$GNB_PID" -n tc filter add \
            dev "$N3_DEV" protocol ip parent 1: prio 1 \
            flower dst_ip 172.22.0.8 ip_proto udp \
            dst_port 2152 classid 1:3

    else

        nsenter -t "$UPF_PID" -n tc qdisc replace \
            dev eth1 root netem loss 1%

    fi

    nsenter -t "$UPF_PID" -n tcpdump \
        -i eth0 -nn -s 256 \
        -w "captures/${CONDITION}_n3.pcap" \
        'udp port 2152' \
        2> "results/degraded/${CONDITION}_n3_capture.log" &
    CAP1=$!

    nsenter -t "$UPF_PID" -n tcpdump \
        -i eth1 -nn -s 256 \
        -w "captures/${CONDITION}_n6.pcap" \
        2> "results/degraded/${CONDITION}_n6_capture.log" &
    CAP2=$!

    sleep 2

    kill -0 "$CAP1"
    kill -0 "$CAP2"

    echo "TCP test"

    nsenter -t "$UE_PID" -n timeout 40 iperf3 \
        -c 10.20.6.21 -B 10.45.0.2 \
        -b 100M -t 10 -J \
        > "results/degraded/${CONDITION}_tcp.json"

    echo "UDP test"

    nsenter -t "$UE_PID" -n timeout 40 iperf3 \
        -c 10.20.6.21 -B 10.45.0.2 \
        -u -b 30M -l 1200 -t 10 -J \
        > "results/degraded/${CONDITION}_udp.json"

    nsenter -t "$GNB_PID" -n tc -s qdisc show dev "$N3_DEV" \
        > "results/degraded/${CONDITION}_gnb_queue.txt"

    nsenter -t "$UPF_PID" -n tc -s qdisc show dev eth1 \
        > "results/degraded/${CONDITION}_upf_queue.txt"

    cleanup
    echo "$CONDITION completed"

done

echo "ALL DEGRADED CAPTURES COMPLETED"

nsenter -t "$UE_PID" -n ping \
    -I uesimtun0 -c 5 10.20.6.20 \
    | tee results/degraded/recovery.txt

