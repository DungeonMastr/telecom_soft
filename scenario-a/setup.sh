#!/bin/bash
set -e

for NS in ue access core
do
    ip netns add "$NS"
    ip -n "$NS" link set lo up
done

# UE - Access
ip link add ue0 type veth peer name acc0
ip link set ue0 netns ue
ip link set acc0 netns access

# Access - Core
ip link add acc1 type veth peer name core0
ip link set acc1 netns access
ip link set core0 netns core

# Core - Host
ip link add core1 type veth peer name p1host
ip link set core1 netns core

# IP addressing
ip -n ue addr add 10.0.1.10/24 dev ue0
ip -n access addr add 10.0.1.1/24 dev acc0
ip -n access addr add 10.0.2.1/24 dev acc1
ip -n core addr add 10.0.2.2/24 dev core0
ip -n core addr add 10.0.3.2/24 dev core1
ip addr add 10.0.3.1/24 dev p1host

# Activate interfaces
ip -n ue link set ue0 up
ip -n access link set acc0 up
ip -n access link set acc1 up
ip -n core link set core0 up
ip -n core link set core1 up
ip link set p1host up

# Enable forwarding
ip netns exec access sysctl -w net.ipv4.ip_forward=1
ip netns exec core sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv4.ip_forward=1

# Routing
ip -n ue route add default via 10.0.1.1
ip -n access route add default via 10.0.2.2
ip -n core route add 10.0.1.0/24 via 10.0.2.1
ip -n core route add default via 10.0.3.1

ip route add 10.0.1.0/24 via 10.0.3.2
ip route add 10.0.2.0/24 via 10.0.3.2

# Docker network
docker network create \
    --driver bridge \
    --subnet 10.0.4.0/24 \
    --gateway 10.0.4.1 \
    --opt com.docker.network.bridge.name=p1br \
    --opt com.docker.network.bridge.gateway_mode_ipv4=nat-unprotected \
    p1-data

# Application servers
docker run -d --name p1-nginx \
    --network p1-data --ip 10.0.4.10 \
    nginx:alpine

docker run -d --name p1-iperf3 \
    --network p1-data --ip 10.0.4.20 \
    networkstatic/iperf3 -s

# Firewall
iptables -I DOCKER-USER 1 \
    -i p1host -o p1br \
    -s 10.0.1.0/24 -d 10.0.4.0/24 \
    -j ACCEPT

iptables -I DOCKER-USER 1 \
    -i p1br -o p1host \
    -s 10.0.4.0/24 -d 10.0.1.0/24 \
    -m conntrack --ctstate ESTABLISHED,RELATED \
    -j ACCEPT

echo "Scenario A deployed successfully."
