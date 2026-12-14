#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

if [[ $EUID -ne 0 ]]; then
    echo "Run using sudo bash setup.sh"
    exit 1
fi

if [[ ! -d docker_open5gs/.git ]]; then
    git clone https://github.com/herlesupreeth/docker_open5gs.git
fi

cd docker_open5gs

git checkout "$(cat ../upstream-version.txt)"

docker pull ghcr.io/herlesupreeth/docker_open5gs:master
docker tag ghcr.io/herlesupreeth/docker_open5gs:master docker_open5gs:latest

docker pull ghcr.io/herlesupreeth/docker_ueransim:master
docker tag ghcr.io/herlesupreeth/docker_ueransim:master docker_ueransim:latest

docker pull mongo:6.0

sed -i 's|^UE_IPV4_INTERNET=.*|UE_IPV4_INTERNET=10.45.0.0/24|' .env

docker compose -f sa-deploy.yaml up -d \
    mongo nrf scp nssf pcf udm udr ausf bsf \
    amf smf webui upf

echo "5G Core deployed."

echo "Configure the test subscriber in the WebUI:"
echo "http://localhost:9999"

read -r -p "Press Enter after saving the subscriber..."

docker compose -f nr-gnb.yaml up -d

sleep 5

docker compose -f nr-ue.yaml up -d

sleep 5

if ! docker network inspect p1-n6 >/dev/null 2>&1; then
    docker network create \
        --driver bridge \
        --subnet 10.20.6.0/24 \
        --gateway 10.20.6.1 \
        --opt com.docker.network.bridge.name=p1n6 \
        p1-n6
fi

if ! docker inspect upf \
    -f '{{json .NetworkSettings.Networks}}' | grep -q '"p1-n6"'; then

    docker network connect \
        --ip 10.20.6.10 \
        --gw-priority=-1 \
        p1-n6 upf
fi

if ! docker inspect p1b-nginx >/dev/null 2>&1; then
    docker run -d \
        --name p1b-nginx \
        --network p1-n6 \
        --ip 10.20.6.20 \
        nginx:alpine
else
    docker start p1b-nginx
fi

if ! docker inspect p1b-iperf3 >/dev/null 2>&1; then
    docker run -d \
        --name p1b-iperf3 \
        --network p1-n6 \
        --ip 10.20.6.21 \
        networkstatic/iperf3 -s
else
    docker start p1b-iperf3
fi

docker ps

docker exec nr_ue ping \
    -I uesimtun0 -c 5 10.20.6.20

echo "Scenario B deployment completed."

