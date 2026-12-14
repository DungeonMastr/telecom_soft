#!/bin/bash
set -e

cleanup() {
    ip netns exec access tc qdisc del dev acc1 root 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cleanup

echo "PHASE 1: Baseline"
date -Is
sleep 120

echo "PHASE 2: 50 ms delay"
date -Is
ip netns exec access tc qdisc replace dev acc1 root netem delay 50ms
sleep 120

echo "PHASE 3: 1% packet loss"
date -Is
ip netns exec access tc qdisc replace dev acc1 root netem loss 1%
sleep 120

echo "PHASE 4: 20 Mbps bandwidth limit"
date -Is
ip netns exec access tc qdisc replace dev acc1 root netem rate 20mbit
sleep 120

echo "PHASE 5: Recovery"
date -Is
cleanup
sleep 120

echo "Experiment completed successfully."
date -Is
