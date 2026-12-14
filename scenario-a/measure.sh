#!/bin/bash

set -e
export LC_ALL=C

mkdir -p results

UE=ue
NGINX=10.0.4.10
IPERF=10.0.4.20
REPEATS=3

cleanup() {
    ip netns exec access tc qdisc del dev acc1 root 2>/dev/null || true
    ip netns exec core tc qdisc del dev core1 root 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for CONDITION in baseline delay50 loss1 rate20 core_delay50 recovery
do
    cleanup

    echo "================================"
    echo "Experiment: $CONDITION"
    echo "================================"

    case "$CONDITION" in
        delay50)
            ip netns exec access tc qdisc add dev acc1 root netem delay 50ms
            ;;
        loss1)
            ip netns exec access tc qdisc add dev acc1 root netem loss 1%
            ;;
        rate20)
            ip netns exec access tc qdisc add dev acc1 root netem rate 20mbit
            ;;
        core_delay50)
            ip netns exec core tc qdisc add dev core1 root netem delay 50ms
            ;;
    esac

    mkdir -p "results/$CONDITION"

    for RUN in $(seq 1 "$REPEATS")
    do
        DIR="results/$CONDITION/run_$RUN"
        mkdir -p "$DIR"

        echo "Condition: $CONDITION | Run: $RUN"

        date -Is > "$DIR/timestamp.txt"

        ip netns exec access tc -s qdisc show dev acc1 \
            > "$DIR/qdisc_access_before.txt"

        ip netns exec core tc -s qdisc show dev core1 \
            > "$DIR/qdisc_core_before.txt"

        echo "Measuring ICMP..."
        ip netns exec "$UE" ping -c 20 -i 0.2 -W 2 "$NGINX" \
            > "$DIR/ping.txt" || true

        echo "Measuring TCP..."
        timeout 40s ip netns exec "$UE" iperf3 -c "$IPERF" -t 10 -J \
            > "$DIR/tcp.json" 2> "$DIR/tcp_error.txt" || true

        echo "Measuring UDP..."
        timeout 40s ip netns exec "$UE" iperf3 -c "$IPERF" \
            -u -b 30M -t 10 -J \
            > "$DIR/udp.json" 2> "$DIR/udp_error.txt" || true

        echo "Measuring HTTP..."
        echo "status,connect_s,ttfb_s,total_s,bytes" \
            > "$DIR/http.csv"

        for REQUEST in $(seq 1 10)
        do
            ip netns exec "$UE" curl -s -o /dev/null \
                --max-time 5 \
                -w '%{http_code},%{time_connect},%{time_starttransfer},%{time_total},%{size_download}\n' \
                "http://$NGINX/" \
                >> "$DIR/http.csv" || true

            sleep 0.2
        done

        ip netns exec access tc -s qdisc show dev acc1 \
            > "$DIR/qdisc_access_after.txt"

        ip netns exec core tc -s qdisc show dev core1 \
            > "$DIR/qdisc_core_after.txt"

        sleep 2
    done
done

echo "All experiments completed."
