#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
G=$(docker inspect -f '{{.State.Pid}}' nr_gnb)
U=$(docker inspect -f '{{.State.Pid}}' upf)
g(){ nsenter -t "$G" -n tc "$@"; }
u(){ nsenter -t "$U" -n tc "$@"; }
cleanup(){ g qdisc del dev eth0 root 2>/dev/null || true; u qdisc del dev eth1 root 2>/dev/null || true; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
for phase in baseline n3_delay n3_loss n3_rate n6_delay n6_loss n6_rate recovery; do
 cleanup
 case "$phase" in
 n3_*)
   g qdisc replace dev eth0 root handle 1: prio bands 3 priomap 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
   case "$phase" in n3_delay) args=(delay 50ms);; n3_loss) args=(loss 1%);; n3_rate) args=(rate 20mbit);; esac
   g qdisc add dev eth0 parent 1:3 handle 30: netem limit 1000 "${args[@]}"
   g filter add dev eth0 protocol ip parent 1: prio 1 flower dst_ip 172.22.0.8 ip_proto udp dst_port 2152 classid 1:3;;
 n6_delay) u qdisc replace dev eth1 root netem delay 50ms;;
 n6_loss) u qdisc replace dev eth1 root netem loss 1%;;
 n6_rate) u qdisc replace dev eth1 root netem rate 20mbit;;
 esac
 echo "$phase $(date -Is)"
 sleep 120
 g -s qdisc show dev eth0
 u -s qdisc show dev eth1
done
cleanup
echo "FINISHED $(date -Is)"
