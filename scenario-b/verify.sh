#!/bin/bash
set -e

echo "=== SOFTWARE VERSIONS ==="
uname -a
docker --version
docker compose version

echo "=== CONTAINERS ==="
docker ps

echo "=== NETWORKS ==="
docker network ls

echo "=== UE INTERFACES ==="
docker exec nr_ue ip -4 addr

echo "=== UPF INTERFACES ==="
docker exec upf ip -4 addr

echo "=== UPF ROUTING ==="
docker exec upf ip route

echo "=== N6 NETWORK ==="
docker network inspect p1-n6

echo "=== UE CONNECTIVITY ==="
docker exec nr_ue ping \
    -I uesimtun0 -c 10 10.20.6.20

UE_PID=$(docker inspect -f '{{.State.Pid}}' nr_ue)

echo "=== HTTP TEST ==="
nsenter -t "$UE_PID" -n curl \
    --interface uesimtun0 \
    -I http://10.20.6.20

echo "=== VERIFICATION COMPLETED ==="
