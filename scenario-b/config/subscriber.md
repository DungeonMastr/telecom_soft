# Laboratory 5G Subscriber

| Parameter | Value |
|---|---|
| MCC | 001 |
| MNC | 01 |
| TAC | 1 |
| IMSI | 001011234567895 |
| Subscriber Key | 8baf473f2f8fd09487cccbd7097c6862 |
| Operator Key Type | OP |
| Operator Key | 11111111111111111111111111111111 |
| Authentication AMF | 8000 |
| DNN | internet |
| SST | 1 |
| SD | Not configured |
| PDU Session Type | IPv4 |
| UE Address Pool | 10.45.0.0/24 |
| Address Allocation | Dynamic |

## Subscriber provisioning

1. Deploy the Open5GS Core.
2. Open http://localhost:9999.
3. Add a subscriber using the parameters above.
4. Save the subscriber.
5. Start the UERANSIM gNB and UE.
6. Verify successful registration and PDU session establishment.
