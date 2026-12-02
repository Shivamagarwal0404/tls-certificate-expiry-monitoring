# TLS Certificate Monitoring Runbook

## 1. Purpose

This runbook explains how to monitor TLS certificates, investigate expiry alerts, troubleshoot failures, and verify recovery in the personal monitoring lab.

## 2. Monitoring Components

| Component | Purpose | Port |
|---|---|---|
| Prometheus | Metrics collection and alert evaluation | 9090 |
| Blackbox Exporter | HTTPS endpoint and certificate monitoring | 9115 |
| Alertmanager | Alert management | 9093 |
| Grafana | Monitoring dashboard | 3000 |
| TLS Demo Nginx | Test HTTPS endpoint | 8443 |

## 3. Access Monitoring Tools

- Prometheus: http://localhost:9090
- Prometheus Targets: http://localhost:9090/targets
- Prometheus Alerts: http://localhost:9090/alerts
- Alertmanager: http://localhost:9093
- Grafana: http://localhost:3000
- Blackbox Exporter: http://localhost:9115

## 4. Check Certificate Expiry

Run this PromQL query in Prometheus:

```promql
(probe_ssl_earliest_cert_expiry - time()) / 86400
```

The result shows the remaining certificate validity in days.

To check the certificate expiry timestamp:

```promql
probe_ssl_earliest_cert_expiry
```

## 5. Alert Thresholds

| Remaining validity | Alert name | Severity |
|---|---|---|
| Below 21 days | TLSCertificateExpiringIn21Days | Warning |
| Below 7 days | TLSCertificateExpiringIn7Days | Warning |
| Below 1 day | TLSCertificateExpiringIn1Day | Critical |

Alerts are evaluated by Prometheus and forwarded to Alertmanager.

## 6. Check Endpoint Health

Run:

```promql
probe_success
```

- 1 = Endpoint probe successful.
- 0 = Endpoint probe failed.

## 7. Troubleshooting

### Check container status

```bash
docker compose ps
```

### Check service logs

```bash
docker compose logs -f prometheus
docker compose logs -f blackbox-exporter
docker compose logs -f alertmanager
docker compose logs -f tls-demo
docker compose logs -f grafana
```

### Test HTTPS endpoint

```bash
curl -k https://localhost:8443
```

Expected response:

```text
TLS Certificate Monitoring Lab is Working!
```

### Check Prometheus targets

Open:

http://localhost:9090/targets

Confirm the required monitoring targets show UP.

### Inspect certificate details

```bash
openssl x509 -in tls-demo/certs/tls-demo.crt -noout -subject -issuer -dates
```

### Respond to expiry alerts

1. Identify the affected endpoint.
2. Check its certificate expiry date.
3. Identify the certificate owner.
4. Renew or replace the certificate through the approved process.
5. Verify the new certificate expiry date.
6. Confirm the endpoint is healthy.
7. Confirm the relevant Prometheus alert is resolved.

## 8. Restart and Recovery

Restart services:

```bash
docker compose restart
```

Stop the lab:

```bash
docker compose down
```

Start the lab:

```bash
docker compose up -d
```

Check service status:

```bash
docker compose ps
```

## 9. Lab Safety and Limitations

- Uses a self-managed lab certificate.
- No company production servers or private credentials are used.
- Certificate verification is disabled only for the self-signed lab endpoint.
- Never commit private keys or local backups to Git.
- Mattermost notification delivery is not configured.
- Local certificate file monitoring using x509-certificate-exporter is not implemented.
- Automated certificate renewal is not implemented.

