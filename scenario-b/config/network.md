# Scenario B Network Configuration

## 5G Core and RAN

| Component | IP address |
|---|---|
| MongoDB | 172.22.0.2 |
| SMF | 172.22.0.7 |
| UPF | 172.22.0.8 |
| AMF | 172.22.0.10 |
| NRF | 172.22.0.12 |
| gNB | 172.22.0.23 |
| UE Docker interface | 172.22.0.24 |
| PCF | 172.22.0.27 |
| UE tunnel | 10.45.0.2 |
| UPF tunnel gateway | 10.45.0.1 |

## N6 Data Network

| Component | Address |
|---|---|
| Subnet | 10.20.6.0/24 |
| Docker bridge | p1n6 |
| UPF N6 interface | 10.20.6.10 |
| Nginx | 10.20.6.20:80 |
| iperf3 | 10.20.6.21:5201 |

## Interfaces

- N2: NGAP over SCTP, port 38412.
- N3: GTP-U over UDP, port 2152.
- N4: PFCP over UDP, port 8805.
- N6: Ordinary IP application traffic.
- SBI: HTTP-based network function communication.
- Native Open5GS metrics: TCP port 9091.

## Impairments

N3 impairments are applied to uplink GTP-U traffic
at the gNB using a Linux flower classifier.

N6 impairments are applied to the UPF eth1
outgoing interface using Linux NetEm.

Each experimental condition is repeated three times.
