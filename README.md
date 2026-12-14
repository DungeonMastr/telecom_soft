# DE0849 Telecommunications Software

## Project 1
Network Deployment, Measurement, and Observability

Author: Aleksandrs Olins
University: Riga Technical University

## Scenario A
Hybrid Linux and Docker telecommunications network.

Architecture:
UE -> Access Router -> Core Gateway -> Linux Host
-> Docker Data Network -> Application Services

### Requirements
- Ubuntu 24.04 LTS
- Docker Engine
- Docker Compose
- iproute2
- iperf3
- tcpdump
- TShark
- Python 3
- NumPy, pandas, Matplotlib

### Deployment
On a clean Linux environment:

cd scenario-a
sudo bash setup.sh
sudo bash verify.sh

### Performance measurements

sudo bash measure.sh

Experimental conditions:
- Baseline
- 50 ms delay
- 1% packet loss
- 20 Mbps bandwidth limitation
- 50 ms delay at the Core Gateway
- Recovery

Each condition is measured three times.

### Monitoring

cd monitoring
sudo docker compose up -d
sudo python3 collect_metrics.py

Prometheus: http://localhost:9090
Grafana: http://localhost:3000

Import scenario-a-dashboard.json into Grafana.

### Known limitations
- All network functions operate within one Linux kernel.
- Virtual throughput does not represent physical link capacity.
- Packet capture and segmentation offloading can affect measurements.
- Docker nat-unprotected gateway mode is intended for this laboratory network.
- The deployment script requires a clean environment.

## Scenario B
Advanced software-based 5G Standalone telecommunications network.

Implementation pending.
