#!/bin/bash

echo "=== SYSTEM ==="
uname -a
docker --version
docker compose version

echo "=== NAMESPACES ==="
ip netns list

echo "=== NETWORK CONFIGURATION ==="

for NS in ue access core
do
    echo "--- $NS ---"
    ip -n "$NS" -br addr
    ip -n "$NS" route
done

echo "=== HOST ROUTING ==="
ip route

echo "=== DOCKER ==="
docker ps
docker network inspect p1-data

echo "=== LISTENING PORTS ==="

for C in p1-nginx p1-iperf3
do
    PID=$(docker inspect -f '{{.State.Pid}}' "$C")
    echo "--- $C ---"
    nsenter -t "$PID" -n ss -tulnp
done

echo "=== FIREWALL ==="
iptables -L DOCKER-USER -n -v

echo "=== ICMP ==="
ip netns exec ue ping -c 4 10.0.4.10

echo "=== TRACEROUTE ==="
ip netns exec ue traceroute -n -m 6 -w 1 10.0.4.10

echo "=== HTTP ==="
ip netns exec ue curl -I --max-time 5 http://10.0.4.10

echo "=== END ==="
