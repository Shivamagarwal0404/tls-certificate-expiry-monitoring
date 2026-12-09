# TLS Certificate Expiry Monitoring

A Docker-based DevOps monitoring project that monitors TLS certificate expiry using Prometheus, Blackbox Exporter, and x509-certificate-exporter. It evaluates certificate expiry alerts through Alertmanager, sends notifications to Mattermost, and visualizes certificate health in Grafana.

**GitHub Repository:** https://github.com/Shivamagarwal0404/tls-certificate-expiry-monitoring

## 1. Project Overview

Expired TLS certificates can cause service interruptions, failed API requests, and broken secure connections.

This project demonstrates how to monitor certificate validity through two independent monitoring paths:

- **Blackbox Exporter:** Checks the HTTPS endpoint and collects TLS certificate expiry metrics.
- **x509-certificate-exporter:** Reads the certificate file and exposes X.509 certificate metrics.

Prometheus collects the metrics and evaluates certificate expiry rules. Alertmanager manages notifications and sends firing and resolved alerts to a Mattermost channel.

All endpoints and certificate records are fictional lab examples. This project runs in a personal Ubuntu and Docker environment.

## 2. Architecture

```text
                 TLS Demo (Nginx HTTPS)
                         |
             +-----------+-----------+
             |                       |
             v                       v
      Blackbox Exporter       x509-certificate-exporter
             |                       |
             +-----------+-----------+
                         |
                         v
                     Prometheus
                         |
                  Certificate Metrics
                         |
                    Alert Rules
                 (21, 7, 1 days)
                         |
                         v
                    Alertmanager
                         |
                         v
                      Mattermost
                    (devops-alerts)

                  Grafana Dashboard
                         |
                         v
                Certificate Visualization
```

## 3. Technologies Used

| Technology | Purpose |
|---|---|
| Docker | Containerization |
| Docker Compose | Multi-container management |
| Nginx | HTTPS demo endpoint |
| OpenSSL | TLS certificate generation |
| Prometheus | Metrics collection and alert evaluation |
| Blackbox Exporter | HTTPS endpoint and TLS certificate monitoring |
| x509-certificate-exporter | X.509 certificate file monitoring |
| Alertmanager | Alert grouping, inhibition, and notification delivery |
| Mattermost | Alert notifications |
| Grafana | Monitoring dashboard |
| Ubuntu Linux | Lab environment |
| Git and GitHub | Version control and project hosting |

## 4. Project Structure

```text
tls-certificate-expiry-monitoring/
│
├── alertmanager/
│   ├── alertmanager.yml
│   └── mattermost_webhook_url       # Local secret; excluded from Git
│
├── alerts/
│   └── certificate-expiry.yml
│
├── blackbox/
│   └── blackbox.yml
│
├── docs/
│   └── evidence/
│       ├── mattermost-firing-alerts-X509-1-day.png
│       ├── mattermost-firing-alerts-tls-1-day.png
│       ├── mattermost-resolved-tls-1-day-alerts.png
│       └── resolved-mattermost-X509 1-day alert.png
│
├── grafana/
│   ├── dashboards/
│   │   └── tls-certificate-monitoring.json
│   └── provisioning/
│       ├── dashboards/
│       └── datasources/
│           └── prometheus.yml
│
├── inventory/
│   └── certificates.csv
│
├── prometheus/
│   └── prometheus.yml
│
├── runbook/
│   └── README.md
│
├── scripts/
│   └── setup.sh
│
├── tls-demo/
│   ├── certs/
│   │   ├── tls-demo.crt
│   │   └── tls-demo.key
│   └── nginx/
│       └── default.conf
│
├── x509-exporter/
│   └── config.yaml
│
├── docker-compose.yml
├── .gitignore
└── README.md
```

## 5. Prerequisites

Install the following:

- Ubuntu Linux
- Docker Engine
- Docker Compose plugin
- OpenSSL
- Git

Verify installations:

```bash
docker --version
docker compose version
openssl version
git --version
```

## 6. Installation and Setup

Clone the repository:

```bash
git clone https://github.com/Shivamagarwal0404/tls-certificate-expiry-monitoring.git
```

Navigate to the project directory:

```bash
cd tls-certificate-expiry-monitoring
```

Make the setup script executable:

```bash
chmod +x scripts/setup.sh
```

Run the setup script:

```bash
./scripts/setup.sh
```

The setup script checks dependencies, generates a self-signed TLS certificate if required, creates a local Mattermost webhook placeholder if missing, and starts the monitoring stack.

Check running containers:

```bash
docker compose ps
```

## 7. Mattermost Notification Setup

Mattermost is used to receive certificate expiry notifications through an incoming webhook.

### Create an incoming webhook

1. Log in to your Mattermost instance.
2. Open Integrations.
3. Select Incoming Webhooks.
4. Create a webhook and select the `devops-alerts` channel.
5. Copy the generated webhook URL.

### Configure the local webhook file

The webhook URL must remain private and must not be committed to Git.

The local file is:

```text
alertmanager/mattermost_webhook_url
```

Configure it with the generated webhook URL, using the Docker service hostname:

```text
http://mattermost:8065/hooks/WEBHOOK_ID
```

Replace `WEBHOOK_ID` with the ID from your own incoming webhook. Do not use `127.0.0.1` or `localhost` in this URL because Alertmanager runs inside a separate container.

The webhook file is mounted read-only into Alertmanager. The setup script creates a placeholder when the file is missing.

Restart Alertmanager after configuring the webhook:

```bash
docker compose restart alertmanager
```

Mattermost is available locally at:

```text
http://localhost:8065
```

### Notification behavior

- Alertmanager groups notifications by alert name.
- 1-day critical alerts inhibit their corresponding 7-day and 21-day warnings.
- Firing and resolved notifications are enabled using `send_resolved: true`.
- Notifications are delivered to `devops-alerts`.

## 8. Access Services

| Service | Local URL |
|---|---|
| Grafana | http://localhost:3000 |
| Prometheus | http://localhost:9090 |
| Alertmanager | http://localhost:9093 |
| Blackbox Exporter | http://localhost:9115 |
| Mattermost | http://localhost:8065 |
| x509-certificate-exporter | http://localhost:9793 |
| TLS Demo | https://localhost:8443 |

Grafana default username:

```text
admin
```

The Grafana password is configured locally. Change any initial/default password before use.

## 9. TLS Certificate Monitoring

The project uses a self-signed X.509 certificate generated using OpenSSL.

Certificate details:

- Certificate type: Self-signed X.509
- Algorithm: RSA 2048-bit
- Validity period: 30 days by default
- Common Name: tls-demo
- Subject Alternative Name: DNS:tls-demo

### Blackbox Exporter metric

```promql
probe_ssl_earliest_cert_expiry
```

Calculate remaining certificate validity in days:

```promql
(probe_ssl_earliest_cert_expiry - time()) / 86400
```

### x509-certificate-exporter metric

```promql
x509_cert_not_after
```

Calculate remaining validity in days:

```promql
(x509_cert_not_after - time()) / 86400
```

The x509 exporter reads the public certificate file mounted at `/certs/tls-demo.crt`. The private key is not mounted into the exporter.

## 10. Alert Configuration

Prometheus evaluates eight alert rules.

| Alert | Condition | Severity |
|---|---|---|
| TLSCertificateExpiringIn21Days | Less than 21 days | Warning |
| TLSCertificateExpiringIn7Days | Less than 7 days | Warning |
| TLSCertificateExpiringIn1Day | Less than 1 day | Critical |
| X509CertificateExpiringIn21Days | Less than 21 days | Warning |
| X509CertificateExpiringIn7Days | Less than 7 days | Warning |
| X509CertificateExpiringIn1Day | Less than 1 day | Critical |
| X509CertificateExpired | Certificate expired | Critical |
| TLSProbeFailure | HTTPS probe fails for more than 5 minutes | Critical |

Alertmanager inhibition rules prioritize 1-day critical alerts over their corresponding 7-day and 21-day warning alerts.

## 11. Grafana Dashboard

The Grafana dashboard contains five panels:

1. TLS Certificate Days Remaining
2. TLS Endpoint Status
3. Certificate Expiry Status
4. Certificate Inventory (including remaining validity in weeks)
5. Active Alerts

The Active Alerts panel displays currently firing Prometheus alerts.

Prometheus is configured as the Grafana data source.
Prometheus is configured as the Grafana data source.

## 12. Testing and Validation

The following tests were performed in the local lab:

- Verified Docker Compose service startup.
- Verified TLS endpoint availability through Blackbox Exporter.
- Checked certificate expiry metrics in Prometheus.
- Verified Blackbox and x509 exporter metrics.
- Tested 21-day, 7-day, and 1-day expiry alert rules.
- Verified alert inhibition behavior.
- Confirmed Mattermost firing notification delivery.
- Confirmed Mattermost resolved notification delivery.
- Verified Grafana dashboard functionality.
- Stopped the TLS demo container to simulate endpoint failure.
- Verified the probe returned `0` during endpoint failure.
- Restarted the TLS demo container and verified endpoint recovery.

Example endpoint health query:

```promql
probe_success
```

Expected values:

- `1` = Endpoint is UP.
- `0` = Endpoint is DOWN.

Mattermost test screenshots are available in:

```text
docs/evidence/
```

## 13. Troubleshooting

Check running containers:

```bash
docker compose ps
```

View container logs:

```bash
docker compose logs
```

View individual service logs:

```bash
docker compose logs prometheus
docker compose logs blackbox-exporter
docker compose logs alertmanager
docker compose logs grafana
docker compose logs mattermost
docker compose logs x509-exporter
```

Validate Alertmanager configuration:

```bash
docker compose exec alertmanager amtool check-config /etc/alertmanager/alertmanager.yml
```

Validate Docker Compose configuration:

```bash
docker compose config -q
```

Restart the monitoring stack:

```bash
docker compose restart
```

Stop the project without deleting persistent volumes:

```bash
docker compose down
```

## 14. Security and Lab Limitations

- This project uses a self-signed TLS certificate for demonstration.
- Blackbox Exporter skips certificate verification for the self-signed lab certificate.
- The Mattermost webhook URL and TLS private key are excluded from Git.
- The x509 exporter receives only the public certificate file.
- All endpoints and inventory records are fictional lab examples.
- No company production servers or credentials are used.
- Automated certificate renewal is not implemented.
- The Mattermost preview image is intended for local demonstration, not production deployment.

**Important:** Disabling TLS verification is only suitable for this controlled lab. Production monitoring should validate certificates against trusted certificate authorities.

## 15. Future Enhancements

- Improve certificate inventory and multi-endpoint monitoring.
- Implement automated certificate renewal.
- Extend monitoring to additional infrastructure and cloud endpoints.

## 16. Project Status

**Status: Local Lab Implementation Completed**
The project demonstrates TLS certificate expiry monitoring through Blackbox Exporter and x509-certificate-exporter, Prometheus alert evaluation, Alertmanager inhibition, Mattermost firing/resolved notifications, and Grafana visualization.

## 17. Author and Repository

**GitHub:** https://github.com/Shivamagarwal0404

**Project Repository:** https://github.com/Shivamagarwal0404/tls-certificate-expiry-monitoring
