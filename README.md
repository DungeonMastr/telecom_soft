# Project 1: Network Deployment, Measurement and Observability

**Author:** Aleksandrs Oliņš  
**University:** Riga Technical University  
**Course:** DE0849 Telecommunications Software  
**Date:** 14 December 2026

## 1. Project Overview

The objective of this project was to deploy, configure and evaluate two software-based telecommunications networks under normal and degraded operating conditions.

The investigation focused on end-to-end connectivity, protocol behaviour, network performance, service availability and network observability.

Two experimental scenarios were implemented:

- **Scenario A:** Software-based telecommunications network using Linux network namespaces and Docker.
- **Scenario B:** Standalone 5G network using Open5GS and UERANSIM.

Both scenarios followed the engineering workflow:

**Deploy → Verify → Observe → Measure → Diagnose → Explain**

A total of **42 benchmark experiments** were conducted, including baseline measurements, controlled network degradation and recovery tests.

## 2. Experimental Environment

| Component | Specification |
|---|---|
| Operating system | Ubuntu 24.04.4 LTS |
| Virtualization | Windows Subsystem for Linux 2 (WSL2) |
| Kernel | 6.6.87.2-microsoft-standard-WSL2 |
| Logical processors | 12 |
| Available RAM | 7.4 GiB |
| Containerization | Docker Engine and Docker Compose |
| 5G Core | Open5GS |
| Radio Access Network | UERANSIM |
| Application server | Nginx |
| Performance measurement | iperf3 |
| Packet analysis | tcpdump and TShark |
| Network impairment | Linux Traffic Control and NetEm |
| Monitoring | Prometheus and Grafana |
| Data analysis | Python, pandas, NumPy and Matplotlib |

Both scenarios operated on the same physical computer within a virtualized environment.

## 3. Repository Structure and Deliverables

| Directory | Description |
|---|---|
| [scenario-a/](scenario-a/) | Linux namespace configuration, deployment scripts, verification and experimental results |
| [scenario-b/](scenario-b/) | Open5GS and UERANSIM configuration, measurement scripts and 5G experiments |
| [monitoring/](monitoring/) | Prometheus configuration, Grafana dashboards, metric collectors and monitoring results |
| [analysis/](analysis/) | Python data processing, statistical analysis and visualization scripts |

The project deliverables include:

- Two operational telecommunications network scenarios.
- Automated deployment and verification scripts.
- Network performance measurement scripts.
- Controlled network degradation experiments.
- Packet-level protocol analysis.
- Prometheus monitoring infrastructure.
- Grafana dashboards.
- Structured experimental datasets.
- Statistical summaries and performance visualizations.
- Failure diagnosis and recovery verification.

## 4. Experimental Methodology

Each experimental condition was repeated three times to evaluate measurement consistency and reduce the influence of individual fluctuations.

### 4.1 Measurement parameters

| Measurement | Configuration |
|---|---|
| ICMP | 20 ping requests per run |
| TCP | 10-second unrestricted iperf3 test |
| UDP | 10-second iperf3 test |
| UDP offered bitrate | 30 Mbps |
| HTTP | 10 independent requests per run |
| Repetitions | 3 per condition |
| Scenario A | 6 conditions, 18 runs |
| Scenario B | 8 conditions, 24 runs |
| Total benchmark runs | 42 |
| Total HTTP requests | 420 |

### 4.2 Controlled network conditions

The following impairments were introduced using Linux Traffic Control and NetEm.

| Condition | Configuration | Purpose |
|---|---|---|
| Baseline | No artificial impairment | Establish reference performance |
| Delay | 50 ms one-way delay | Investigate latency sensitivity |
| Packet loss | 1% random loss | Evaluate transport protocol behaviour |
| Rate limitation | 20 Mbps | Investigate bandwidth restrictions |
| Recovery | Removal of impairments | Verify restoration of normal operation |

Network impairments were introduced individually to isolate their effects.

### 4.3 Performance indicators

The measurements covered three main layers.

**Network layer**

- Round-trip time (RTT)
- ICMP packet loss
- Packet delivery

**Transport layer**

- TCP receiver throughput
- TCP retransmissions
- UDP receiver throughput
- UDP packet loss
- UDP jitter

**Application layer**

- HTTP response time
- HTTP success rate
- Application availability

All results presented in the following tables represent the arithmetic mean of three experimental runs.

---

# 5. Scenario A: Software-Based Telecommunications Network

## 5.1 Network Architecture

Scenario A implemented a hybrid Linux and Docker architecture. Linux network namespaces represented the user equipment, access network and core network. Docker containers provided application and performance measurement services.

```text
                    UE / Client
                    10.0.1.10
                         |
                         | veth
                         |
                   Access Router
                    10.0.1.1
                    10.0.2.1
                         |
                         | veth
                         |
                   Core Gateway
                    10.0.2.2
                    10.0.3.2
                         |
                         | veth
                         |
                     Linux Host
                    10.0.3.1
                         |
                   Docker Bridge
                    10.0.4.0/24
                    /          \
                   /            \
             Nginx Server    iperf3 Server
              10.0.4.10       10.0.4.20
               TCP 80         TCP/UDP 5201
```

### IP addressing and interfaces

| Network entity | Interface | IP address |
|---|---|---|
| UE | ue0 | 10.0.1.10/24 |
| Access Router | acc0 | 10.0.1.1/24 |
| Access Router | acc1 | 10.0.2.1/24 |
| Core Gateway | core0 | 10.0.2.2/24 |
| Core Gateway | core1 | 10.0.3.2/24 |
| Linux Host | p1host | 10.0.3.1/24 |
| Nginx | Container interface | 10.0.4.10 |
| iperf3 | Container interface | 10.0.4.20 |

Virtual Ethernet pairs provided connectivity between namespaces, while static routing and IP forwarding enabled communication across the complete network path.

The UE used `10.0.1.1` as its default gateway. The access router forwarded traffic to `10.0.2.2`, and the core gateway forwarded traffic to the Linux host through `10.0.3.1`.

## 5.2 End-to-End Verification

Network operation was verified using:

- Network namespace inspection
- Interface and routing table verification
- ICMP connectivity tests
- HTTP requests using curl
- TCP and UDP throughput measurements
- Packet capture analysis

Successful HTTP responses and iperf3 communication confirmed that the complete communication path was operational.

## 5.3 Packet-Level Analysis

TShark captures identified communication between the UE and the application containers.

| Traffic type | Source | Destination | Observation |
|---|---|---|---|
| ICMP | 10.0.1.10 | 10.0.4.10 | 10 requests and 10 replies |
| TCP | 10.0.1.10:43958 | 10.0.4.20:5201 | 124,349 frames |
| UDP | 10.0.1.10:40249 | 10.0.4.20:5201 | 8,633 outbound frames |
| HTTP | 10.0.1.10:48658 | 10.0.4.10:80 | Successful HTTP transaction |

A representative HTTP transaction contained the following packets:

| Frame | Event |
|---|---|
| 28 | HTTP GET / |
| 32 | HTTP 200 OK |

The observed HTTP response time for this transaction was approximately 1.653 ms.

The packet captures confirmed successful bidirectional communication and application-layer functionality.

## 5.4 Experimental Results

Network degradation was introduced on the access router interface `acc1`. An additional delay experiment was conducted on the core gateway interface `core1`.

| Condition | RTT (ms) | TCP (Mbps) | TCP retransmissions | UDP (Mbps) | UDP loss (%) | Jitter (ms) | HTTP (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Baseline | 0.195 | 17,285.72 | 150.7 | 30.00 | 0.00 | 0.029 | 1.96 |
| Access +50 ms | 50.492 | 565.32 | 109.0 | 29.85 | 0.00 | 0.018 | 102.24 |
| Access 1% loss | 0.162 | 7,712.71 | 69,490.0 | 29.70 | 0.97 | 0.029 | 35.53 |
| Access 20 Mbps | 0.248 | 19.06 | 0.0 | 19.43 | 31.35 | 0.477 | 1.20 |
| Core +50 ms | 50.632 | 565.41 | 15.0 | 29.85 | 0.00 | 0.022 | 101.68 |
| Recovery | 0.154 | 17,508.63 | 0.7 | 30.00 | 0.00 | 0.034 | 0.84 |

### Key findings

**Controlled delay**

Introducing 50 ms of one-way delay increased RTT from 0.195 ms to approximately 50.5 ms. TCP throughput decreased from 17.29 Gbps to approximately 565 Mbps.

HTTP response time increased to approximately 102 ms because establishing a new TCP connection and completing an HTTP transaction required approximately two round trips.

The access and core delay experiments produced similar end-to-end results.

**Packet loss**

Introducing 1% random packet loss reduced TCP throughput by approximately 55%. The average number of TCP retransmissions increased to 69,490 per run.

UDP packet loss reached 0.97%, closely matching the configured impairment.

**Rate limitation**

The 20 Mbps bandwidth restriction reduced TCP throughput to 19.06 Mbps and UDP throughput to 19.43 Mbps.

Since the UDP offered bitrate remained at 30 Mbps, the receiver experienced 31.35% packet loss.

UDP jitter increased from 0.029 ms to 0.477 ms.

**Recovery**

After removing the impairments, TCP throughput returned to 17.51 Gbps, and UDP packet loss returned to zero.

## 5.5 Failure Diagnosis and Recovery

During deployment, the UE was initially unable to communicate with the Docker application network.

### Observed symptoms

- 100% ICMP packet loss from the UE.
- Successful HTTP communication from the Linux host.
- Unsuccessful communication between the UE and application containers.

### Investigation

The investigation included routing verification, Docker network inspection, firewall rule analysis and packet counter inspection.

The Docker raw `PREROUTING` rule recorded 88 dropped packets, while the relevant forwarding counters remained at zero.

This indicated that packets were being dropped before reaching the forwarding stage.

### Root cause

Docker network isolation rules prevented externally routed namespace traffic from reaching the application containers.

### Corrective action

The dedicated laboratory Docker bridge was recreated with an appropriate gateway configuration, and forwarding rules were adjusted for the experimental network.

### Recovery verification

| Metric | Before correction | After correction |
|---|---|---|
| ICMP packet loss | 100% | 0% |
| ICMP replies | No replies | 4/4 replies |
| HTTP connectivity from UE | Failed | HTTP 200 OK |
| Application accessibility | Unavailable | Operational |

The experiment demonstrated the importance of examining firewall counters and packet forwarding behaviour when diagnosing connectivity problems.

---

# 6. Scenario B: Standalone 5G Telecommunications Network

## 6.1 Network Architecture

Scenario B extended the previous architecture by introducing a software-based 5G Standalone network using Open5GS and UERANSIM.

The implementation separated the control plane, user plane and monitoring infrastructure.

### User-plane architecture

```text
                  UERANSIM UE
                   10.45.0.2
                   uesimtun0
                       |
                       |
                  UERANSIM gNB
                  172.22.0.23
                       |
                       | N3
                       | GTP-U / UDP 2152
                       |
                   Open5GS UPF
                  172.22.0.8
                  10.20.6.10
                       |
                       | N6 / IP
                       |
                   Data Network
                  10.20.6.0/24
                   /        \
                  /          \
             Nginx Server   iperf3 Server
              10.20.6.20     10.20.6.21
                TCP 80       TCP/UDP 5201
```

### Control-plane architecture

```text
                  UERANSIM gNB
                       |
                       | N2 / NGAP / SCTP
                       |
                      AMF
                       |
             5G Core Service Interfaces
                       |
                      SMF
                       |
                       | N4 / PFCP
                       |
                      UPF
```

### Main network functions

| Function | Description |
|---|---|
| UE | User Equipment |
| gNB | Simulated 5G base station |
| AMF | Access and Mobility Management Function |
| SMF | Session Management Function |
| UPF | User Plane Function |
| NRF | Network Repository Function |
| AUSF | Authentication Server Function |
| UDM | Unified Data Management |
| UDR | Unified Data Repository |
| PCF | Policy Control Function |
| SCP | Service Communication Proxy |
| MongoDB | Subscriber database |

### Interface mapping

| Interface | Endpoints | Protocol | Purpose |
|---|---|---|---|
| UE–gNB | UE and gNB | UERANSIM | Simulated radio access |
| N2 | gNB and AMF | NGAP/SCTP | Control signalling |
| N3 | gNB and UPF | GTP-U/UDP | User-plane transport |
| N4 | SMF and UPF | PFCP | Session and forwarding control |
| N6 | UPF and Data Network | IP | Application connectivity |

## 6.2 UE Registration and PDU Session Establishment

The UE registration procedure was investigated using UERANSIM logs, Open5GS logs and packet captures.

The observed procedure included:

1. PLMN and cell selection.
2. RRC connection establishment.
3. Initial registration request.
4. Authentication request.
5. Authentication synchronization failure.
6. Successful authentication retry.
7. Security mode procedure.
8. Registration acceptance and completion.
9. PDU session establishment.
10. UE IP address assignment and tunnel creation.

### Registration results

| Parameter | Result |
|---|---|
| Connected gNBs | 1 |
| Registered subscribers | 1 |
| Successful initial registrations | 1 |
| Authentication failures | 1 |
| Active PFCP sessions | 1 |
| Active UPF sessions | 1 |
| UE IP address | 10.45.0.2 |
| UE tunnel interface | uesimtun0 |
| Registration time | 94 ms |
| Time from registration start to PDU session success | 343 ms |
| Time from registration start to tunnel availability | 379 ms |

The initial authentication synchronization failure was followed by a successful retry. The UE subsequently completed registration and established a functional PDU session.

## 6.3 Control-Plane Protocol Analysis

The N2 packet capture provided evidence of the registration and authentication procedure.

| Frame | Observed event |
|---|---|
| 17 | Initial UE message and registration request |
| 19 | Authentication request |
| 21 | Authentication synchronization failure |
| 23 | Authentication retry |
| 25 | Authentication response |
| 27 | Security mode command |
| 31 | Initial context setup request |
| 33 | Initial context setup response |
| 45 | PDU session resource setup request |
| 49 | PDU session resource setup response |

The N4 capture confirmed PFCP communication between the SMF and UPF.

| Procedure | Frames | Duration |
|---|---|---:|
| PFCP session establishment | 41–43 | 8.507 ms |
| PDU session resource setup | 45–49 | 1.594 ms |
| PFCP session modification | 51–53 | 0.385 ms |

Open5GS logs also confirmed service discovery, authentication service associations, subscriber management and policy control interactions.

The SMF established communication with the UDM and PCF, while the PCF recorded successful policy associations.

These procedures established the forwarding state required for user-plane communication.

## 6.4 GTP-U Encapsulation and Packet Analysis

Packet captures were collected on both the N3 and N6 interfaces to investigate differences in packet structure.

### N3 protocol hierarchy

```text
Ethernet
 └── Outer IP
      └── UDP
           └── GTP-U
                └── Inner IP
                     ├── ICMP
                     ├── TCP
                     └── UDP
```

### N6 protocol hierarchy

```text
Ethernet
 └── IP
      ├── ICMP
      ├── TCP
      └── UDP
```

### Packet capture comparison

| Parameter | N3 | N6 |
|---|---:|---:|
| Total captured frames | 86,025 | 85,989 |
| GTP-U frames | 86,025 | 0 |
| ICMP frames | 20 | 20 |
| Average ICMP frame size | 142 bytes | 98 bytes |

The observed difference was **44 bytes per sampled ICMP frame**.

The additional overhead resulted from the outer protocol headers and GTP-U encapsulation.

The UPF removed the tunnel headers before forwarding the subscriber traffic to the N6 data network.

Application-layer verification confirmed a successful HTTP GET request, HTTP 200 OK response and an 896-byte response body.

## 6.5 Experimental Configuration

Controlled impairments were introduced separately at two locations.

| Location | Network component | Interface | Traffic |
|---|---|---|---|
| N3 | UERANSIM gNB | eth0 | GTP-U traffic towards UPF |
| N6 | Open5GS UPF | eth1 | IP traffic towards the data network |

The N3 experiment targeted uplink GTP-U traffic on UDP port 2152.

The N6 experiment targeted outgoing traffic from the UPF towards the application network.

This configuration enabled a comparison of the same network impairment at different stages of the 5G user-plane path.

## 6.6 Experimental Results

| Condition | RTT (ms) | TCP (Mbps) | TCP retransmissions | UDP (Mbps) | UDP loss (%) | Jitter (ms) | HTTP (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Baseline | 1.786 | 119.32 | 83.0 | 29.99 | 0.00 | 0.048 | 3.93 |
| N3 +50 ms | 54.047 | 39.21 | 41.3 | 29.84 | 0.00 | 0.054 | 102.73 |
| N3 1% loss | 1.901 | 62.83 | 599.3 | 29.69 | 1.00 | 0.041 | 10.06 |
| N3 20 Mbps | 1.860 | 18.45 | 0.0 | 18.66 | 34.59 | 0.478 | 3.58 |
| N6 +50 ms | 53.394 | 45.26 | 212.7 | 29.84 | 0.00 | 0.027 | 103.00 |
| N6 1% loss | 1.654 | 61.85 | 580.7 | 29.69 | 1.02 | 0.040 | 3.65 |
| N6 20 Mbps | 1.853 | 19.05 | 0.0 | 19.32 | 32.39 | 0.473 | 3.50 |
| Recovery | 1.697 | 121.48 | 83.0 | 29.99 | 0.00 | 0.044 | 3.30 |

## 6.7 N3 and N6 Comparison

### Controlled delay

Introducing 50 ms of delay increased RTT from 1.786 ms to 54.047 ms on N3 and 53.394 ms on N6.

TCP throughput decreased from 119.32 Mbps to:

- **39.21 Mbps on N3**
- **45.26 Mbps on N6**

HTTP response time increased to approximately 103 ms in both experiments.

### Controlled packet loss

Introducing 1% packet loss reduced TCP throughput to approximately 62 Mbps on both interfaces.

TCP retransmissions increased significantly, while UDP packet loss remained close to the configured value.

| Measurement | N3 impairment | N6 impairment |
|---|---:|---:|
| TCP throughput | 62.83 Mbps | 61.85 Mbps |
| Mean TCP retransmissions | 599.3 | 580.7 |
| UDP packet loss | 1.00% | 1.02% |
| TCP retransmissions in separate N6 capture | 547 | 550 |
| Duplicate ACKs in separate N6 capture | 2,613 | 2,383 |

Packet-level observations confirmed TCP retransmission activity and duplicate acknowledgements during degraded conditions.

TCP responded to packet loss through retransmission and congestion control. UDP continued transmitting at the configured offered bitrate without automatic transport-layer retransmissions.

### Controlled rate limitation

Applying a 20 Mbps rate limitation produced the following results.

| Metric | N3 | N6 |
|---|---:|---:|
| TCP throughput | 18.45 Mbps | 19.05 Mbps |
| UDP throughput | 18.66 Mbps | 19.32 Mbps |
| UDP packet loss | 34.59% | 32.39% |
| UDP jitter | 0.478 ms | 0.473 ms |

The N3 rate limitation resulted in slightly lower application-level throughput.

One possible explanation is that the rate limitation on N3 also affected the additional GTP-U encapsulation headers. However, the experiment did not independently isolate this effect from virtualization, scheduling and other processing overhead.

---

# 7. Monitoring and Observability

## 7.1 Monitoring Architecture

Prometheus and Grafana were deployed to provide continuous monitoring of network performance and operational state.

```text
    Active Network Probes      Open5GS Metrics      Node Exporter
              |                       |                   |
              +-----------------------+-------------------+
                                      |
                                 Prometheus
                                      |
                                   Grafana
                                      |
                          Performance Dashboards
```

Packet captures and network-function logs provided additional independent sources of evidence.

## 7.2 Collected Metrics

The monitoring system collected the following performance indicators:

- Network RTT
- ICMP packet loss
- TCP throughput
- TCP retransmissions
- UDP throughput
- UDP packet loss
- UDP jitter
- HTTP response time
- HTTP availability
- UE tunnel state
- Active network impairments
- Open5GS network-function metrics
- Host resource utilization

Monitoring probes used shorter measurement intervals and a TCP target of 100 Mbps. These results were analysed separately from unrestricted benchmark experiments.

Duplicate measurement timestamps were removed, and the first 20 seconds of each experimental phase were excluded to reduce transition effects.

## 7.3 Monitoring Results

| Metric | Scenario A | Scenario B |
|---|---:|---:|
| Baseline RTT | 0.134 ms | 1.774 ms |
| Baseline TCP throughput | 100.29 Mbps | 99.82 Mbps |
| Baseline HTTP response time | 0.767 ms | 3.231 ms |
| Recovery TCP throughput | 100.29 Mbps | 97.74 Mbps |

During the Scenario B N6 packet loss experiment, all eight HTTP monitoring requests completed successfully.

However, two requests experienced significantly increased response times of approximately 200 ms and 976 ms, resulting in an average response time of **149.52 ms**.

This demonstrated that successful application availability does not necessarily guarantee acceptable application performance.

## 7.4 Native Open5GS Metrics

Native Open5GS metrics were collected from the AMF, SMF, UPF and PCF.

| Metric | Observed value |
|---|---:|
| Connected gNBs | 1 |
| Registered subscribers | 1 |
| Successful initial registrations | 1 |
| Authentication failures | 1 |
| Active PFCP peers | 1 |
| Active PFCP sessions | 1 |
| Active SMF sessions | 1 |
| Active UPF sessions | 1 |
| Active PCF sessions | 1 |

An important observation was that the native UPF traffic counters reported zero traffic despite successful application communication and 86,025 captured GTP-U frames on N3.

Consequently, packet captures and application measurements were used to independently verify user-plane operation.

This demonstrated the importance of correlating multiple sources of operational evidence.

---

# 8. Statistical Analysis

Experimental data was processed using Python, pandas and Matplotlib. NumPy was additionally used to verify selected statistical calculations.

Arithmetic means and sample standard deviations were calculated for repeated measurements.

### TCP throughput consistency

| Condition | Run 1 (Mbps) | Run 2 (Mbps) | Run 3 (Mbps) | Mean (Mbps) | Standard deviation (Mbps) |
|---|---:|---:|---:|---:|---:|
| Scenario A baseline | 17,057.62 | 17,473.77 | 17,325.76 | 17,285.72 | 210.94 |
| Scenario B baseline | 115.73 | 121.21 | 121.02 | 119.32 | 3.11 |
| N3 1% loss | 63.32 | 66.46 | 58.71 | 62.83 | 3.90 |
| N6 1% loss | 61.64 | 59.86 | 64.05 | 61.85 | 2.10 |

The baseline measurements demonstrated relatively consistent performance across repeated runs.

The average TCP throughput difference between N3 and N6 under 1% packet loss was approximately 0.98 Mbps. This difference was smaller than the observed standard deviation for either condition.

Therefore, the available measurements were insufficient to establish a consistent performance advantage for either impairment location under random packet loss.

## 9. Scenario A and Scenario B Comparison

| Metric | Scenario A | Scenario B |
|---|---:|---:|
| Baseline RTT | 0.195 ms | 1.786 ms |
| Baseline TCP throughput | 17,285.72 Mbps | 119.32 Mbps |
| Baseline UDP throughput | 30.00 Mbps | 29.99 Mbps |
| Baseline HTTP response time | 1.96 ms | 3.93 ms |
| Baseline UDP loss | 0% | 0% |
| Recovery TCP throughput | 17,508.63 Mbps | 121.48 Mbps |
| HTTP success rate | 100% | 100% |
| Benchmark runs | 18 | 24 |

Scenario A achieved significantly higher TCP throughput and lower latency due to its simpler virtual network architecture.

Scenario B introduced additional software processing, GTP-U encapsulation, simulated radio access and 5G core functionality.

The absolute performance difference reflects the specific software implementations and experimental environment. It cannot be directly interpreted as a comparison between physical wired and commercial 5G networks.

Both scenarios demonstrated successful recovery after removing the configured network impairments.

---

# 10. Limitations

The following limitations should be considered when interpreting the experimental results:

- Both scenarios operated on a single physical computer.
- WSL2 virtualization and Linux scheduling influenced measurement conditions.
- Scenario B used a simulated radio access network without physical radio transmission.
- The experiments used a single UE.
- Each benchmark condition was repeated three times.
- Monitoring probes and benchmark experiments used different measurement configurations.
- Native UPF traffic counters did not fully reflect observed user-plane traffic.
- Raw packet captures and private logs were retained locally and excluded from GitHub.
- The deployment procedure has not been independently validated on a completely clean installation.

---

# 11. Conclusions

Both software-based telecommunications networks were successfully deployed and evaluated.

The main experimental findings were:

1. **Network delay significantly affected TCP and HTTP performance.** Introducing 50 ms of additional one-way delay increased HTTP response time to approximately 102–103 ms in both scenarios.

2. **TCP was sensitive to packet loss.** Introducing 1% random packet loss reduced TCP throughput by approximately half in the 5G environment and increased retransmission activity.

3. **UDP performance depended strongly on the offered bitrate.** Transmitting 30 Mbps through a 20 Mbps restricted link resulted in approximately 31–35% packet loss.

4. **GTP-U encapsulation introduced additional overhead.** Packet captures demonstrated a 44-byte difference between the sampled N3 and N6 ICMP frames.

5. **Application availability alone was insufficient to evaluate service quality.** All 420 benchmark HTTP requests succeeded, although response times increased significantly under degraded conditions.

6. **Multiple observation methods were necessary for reliable diagnosis.** Packet captures, application measurements, network-function logs and monitoring metrics provided complementary information.

7. **Both networks demonstrated successful recovery.** Performance returned close to baseline values after the artificial impairments were removed.

The project demonstrated the complete engineering workflow of network deployment, verification, observation, measurement, failure diagnosis and performance interpretation.

---

# 12. Reproduction Instructions

<details>
<summary>Click to expand deployment and measurement instructions</summary>

## Prerequisites

The experimental environment requires:

- Ubuntu Linux or WSL2
- Docker Engine
- Docker Compose
- Linux network namespaces
- TUN interface support
- SCTP support
- NetEm support
- Administrative privileges

Install the required Linux packages:

```bash
sudo apt update

sudo apt install -y \
    iproute2 \
    iputils-ping \
    traceroute \
    curl \
    iperf3 \
    tcpdump \
    tshark \
    git \
    python3-pandas \
    python3-numpy \
    python3-matplotlib
```

## Clone the repository

```bash
git clone https://github.com/DungeonMastr/telecom_soft.git

cd telecom_soft
```

Use a dedicated laboratory environment. The deployment scripts modify network interfaces, routing and firewall configuration.

Check for subnet conflicts before deployment.

## Scenario A

```bash
cd scenario-a

sudo bash setup.sh

sudo bash verify.sh

sudo bash measure.sh
```

Stop Scenario A active probes and application containers before starting Scenario B to reduce resource contention.

## Scenario B

From the repository root:

```bash
cd scenario-b

sudo bash setup.sh
```

Provision the test subscriber using the Open5GS WebUI:

```text
http://localhost:9999
```

Refer to `scenario-b/config/subscriber.md` for subscriber configuration.

After provisioning:

```bash
sudo bash verify.sh

sudo bash measure.sh

sudo bash capture_degraded.sh
```

The upstream revision is documented in `upstream-version.txt`. Consult the recorded image digests for exact container versions.

Keep laboratory credentials isolated and do not expose the WebUI publicly.

## Monitoring

From the repository root:

```bash
cd monitoring

sudo docker compose up -d
```

Connect Prometheus to the Open5GS core network when running Scenario B.

```bash
docker network connect --gw-priority=-1 <core-network> p1-prometheus
```

Replace `<core-network>` with the actual Docker network name.

Access Grafana at:

```text
http://localhost:3000
```

Import the corresponding dashboard JSON files and select the Prometheus data source.

### Scenario A metric collection

```bash
sudo python3 collect_metrics.py
```

### Scenario B metric collection

```bash
sudo python3 collect_metrics_b.py
```

Run the corresponding demonstration script in a separate terminal.

Benchmark and monitoring probes should not run concurrently.

Scenario B monitoring data can be exported using:

```bash
python3 export_b.py
```

## Data analysis

From the repository root:

```bash
python3 analysis/analyze.py
```

The analysis script generates CSV summaries and PNG visualizations in:

```text
analysis/generated/
```

Generated datasets include:

- `benchmark_runs.csv`
- `benchmark_summary.csv`
- `monitoring_cycles.csv`
- `monitoring_summary.csv`

To analyse another Scenario B measurement campaign, use:

```bash
python3 analysis/analyze.py --b-campaign <directory-name>
```

</details>

---

**Riga Technical University**  
**DE0849 Telecommunications Software**  
**Project 1 — Network Deployment, Measurement and Observability**
