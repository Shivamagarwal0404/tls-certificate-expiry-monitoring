# TLS Certificate Monitoring Runbook

## 1. Purpose

This runbook explains how to set up and operate the TLS Certificate Monitoring Lab, monitor certificate expiry, investigate alerts, perform certificate renewal, troubleshoot failures, and verify recovery.

The project uses Prometheus, Blackbox Exporter, x509-certificate-exporter, Alertmanager, Grafana, and Mattermost.

## 2. Monitoring Components

| Component | Purpose | Port |
|---|---|---|
| Prometheus | Metrics collection and alert evaluation | 9090 |
| Blackbox Exporter | HTTPS endpoint and certificate monitoring | 9115 |
| x509 Certificate Exporter | Local certificate file monitoring | 9793 |
| Alertmanager | Alert management and notifications | 9093 |
| Grafana | Monitoring dashboard | 3000 |
| TLS Demo Nginx | Test HTTPS endpoint | 8443 |
| Mattermost | Alert notification channel | 8065 |

## 3. Fresh Clone Setup

### Requirements

- Linux environment or compatible Docker environment
- Docker Engine
- Docker Compose plugin
- OpenSSL
- Git

### Clone the repository

```bash
git clone https://github.com/Shivamagarwal0404/tls-certificate-expiry-monitoring.git
cd tls-certificate-expiry-monitoring
```

### Start the monitoring lab

```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

The setup script:

1. Checks OpenSSL and Docker availability.
2. Creates the TLS certificate directory.
3. Generates a self-signed certificate and matching private key if either file is missing.
4. Adds the `DNS:tls-demo` Subject Alternative Name.
5. Sets private-key permissions to `600`.
6. Starts Docker Compose services.

The certificate and private key are generated locally and are not committed to Git.

### Verify services

```bash
docker compose ps
```

Check that the required containers are running.

## 4. Access Monitoring Tools

| Tool | URL |
|---|---|
| Prometheus | http://localhost:9090 |
| Prometheus Targets | http://localhost:9090/targets |
| Prometheus Alerts | http://localhost:9090/alerts |
| Alertmanager | http://localhost:9093 |
| Grafana | http://localhost:3000 |
| Blackbox Exporter | http://localhost:9115 |
| x509 Exporter Metrics | http://localhost:9793/metrics |
| Mattermost | http://localhost:8065 |

The Grafana dashboard is provisioned automatically through the Docker Compose configuration.

The local Mattermost preview instance is intended for lab testing.

## 5. Check Certificate Expiry

### Blackbox Exporter

Remaining certificate validity in days:

```promql
(probe_ssl_earliest_cert_expiry - time()) / 86400
```

Certificate expiry timestamp:

```promql
probe_ssl_earliest_cert_expiry
```

These queries monitor HTTPS endpoint certificates.

### x509 Certificate Exporter

Check whether a local certificate is expired:

```promql
x509_cert_expired
```

- `0` = Certificate is not expired.
- `1` = Certificate has expired.

Check remaining validity in days:

```promql
(x509_cert_not_after - time()) / 86400
```

Check certificate expiry timestamp:

```promql
x509_cert_not_after
```

Check exporter source health:

```promql
x509_source_up
```

- `1` = Certificate source is working.
- `0` = Certificate source is unavailable.

Check detected certificate bundles:

```promql
x509_source_bundles
```

## 6. Alert Rules and Inhibition

Prometheus evaluates certificate expiry and endpoint health rules.

### Blackbox Exporter alerts

| Alert name | Condition | Severity |
|---|---|---|
| TLSCertificateExpiringIn21Days | Below 21 days | Warning |
| TLSCertificateExpiringIn7Days | Below 7 days | Warning |
| TLSCertificateExpiringIn1Day | Below 1 day | Critical |

### x509 Exporter alerts

| Alert name | Condition | Severity |
|---|---|---|
| X509CertificateExpiringIn21Days | Below 21 days | Warning |
| X509CertificateExpiringIn7Days | Below 7 days | Warning |
| X509CertificateExpiringIn1Day | Below 1 day | Critical |
| X509CertificateExpired | Certificate expired | Critical |

### Endpoint availability alert

| Alert name | Condition | Severity |
|---|---|---|
| TLSProbeFailure | `probe_success == 0` for 5 minutes | Critical |

### Alertmanager inhibition

Alertmanager uses two inhibition rules:

- A matching Blackbox 1-day alert suppresses its corresponding 7-day and 21-day alerts using the `instance` label.
- A matching x509 1-day alert suppresses its corresponding 7-day and 21-day alerts using the `filename` label.

This reduces duplicate lower-priority notifications when a critical expiry alert is already active.

Inhibited alerts remain visible as suppressed alerts in Alertmanager. They are not deleted.

### Verify alert rules

```bash
docker compose exec prometheus promtool check rules /etc/prometheus/certificate-expiry.yml
```

### Verify Alertmanager configuration

```bash
docker compose exec alertmanager amtool check-config /etc/alertmanager/alertmanager.yml
```

## 7. Check Endpoint and Exporter Health

### Check HTTPS endpoint

```promql
probe_success
```

- `1` = Endpoint probe successful.
- `0` = Endpoint probe failed.

### Check x509 exporter availability

```promql
up{job="x509-certificate-exporter"}
```

- `1` = Exporter is reachable.
- `0` = Exporter is unavailable.

### Check Prometheus targets

Open:

http://localhost:9090/targets

Verify that the Prometheus, Blackbox Exporter, TLS Certificate, and x509 Certificate Exporter targets are healthy.

## 8. Certificate Renewal Procedures

Always identify the certificate owner and use the approved renewal method. Back up existing certificates securely before replacing them.

### 8.1 Certbot Renewal

Certbot is commonly used to obtain and renew certificates from Let's Encrypt and other ACME-compatible certificate authorities.

Check certificate information:

```bash
sudo certbot certificates
```

Test renewal without making changes:

```bash
sudo certbot renew --dry-run
```

Perform renewal:

```bash
sudo certbot renew
```

Verify the renewed certificate:

```bash
sudo openssl x509 -in /etc/letsencrypt/live/example.com/fullchain.pem -noout -subject -issuer -dates
```

Reload the web server after successful renewal:

```bash
sudo systemctl reload nginx
```

Verify the HTTPS endpoint:

```bash
curl -I https://example.com
```

**Expected recovery:**

- Certificate has a new expiry date.
- HTTPS endpoint responds successfully.
- Prometheus reports the updated expiry timestamp.
- The relevant expiry alert resolves after the updated metric is evaluated.

Replace `example.com` with the actual domain. Confirm certificate paths and web server configuration before renewal.

### 8.2 Vault PKI Renewal

HashiCorp Vault PKI can issue and manage certificates for internal services.

Check Vault status:

```bash
vault status
```

Check configured secrets engines:

```bash
vault secrets list
```

Inspect the configured PKI role:

```bash
vault read pki/roles/example-role
```

Issue a new certificate using the appropriate role:

```bash
vault write pki/issue/example-role common_name="service.example.internal"
```

The issue operation returns certificate information and private-key material. Handle the output securely. Do not expose private keys in terminal recordings, logs, screenshots, Git commits, or shared runbooks.

Install the renewed certificate and private key at the approved service paths with appropriate permissions.

Verify the certificate:

```bash
openssl x509 -in service.crt -noout -subject -issuer -dates
```

Reload the affected service using its approved procedure.

Verify the endpoint and monitoring metrics.

**Expected recovery:**

- Vault successfully issues the new certificate.
- The service uses the renewed certificate.
- The x509 exporter detects the updated certificate.
- Prometheus receives the updated expiry timestamp.
- The relevant alert resolves.

Note: Vault mount paths, roles, authentication methods, and PKI configuration depend on the actual environment. These commands are examples for an authorized Vault environment.

### 8.3 Manual Certificate Renewal

Manual renewal is used when certificates are managed outside Certbot or Vault.

The following procedure is for the self-signed TLS demo certificate only.

**Step 1: Inspect the existing certificate**

```bash
openssl x509 -in tls-demo/certs/tls-demo.crt -noout -subject -issuer -dates
```

**Step 2: Generate a new certificate**

```bash
openssl req -x509 -nodes -newkey rsa:2048 \
  -keyout tls-demo/certs/tls-demo.key \
  -out tls-demo/certs/tls-demo.crt \
  -days 30 \
  -subj "/CN=tls-demo" \
  -addext "subjectAltName=DNS:tls-demo"
```

**Step 3: Restrict private-key permissions**

```bash
chmod 600 tls-demo/certs/tls-demo.key
```

**Step 4: Verify the certificate**

```bash
openssl x509 -in tls-demo/certs/tls-demo.crt -noout -subject -issuer -dates
```

Verify that the certificate and private key match:

```bash
openssl x509 -in tls-demo/certs/tls-demo.crt -pubkey -noout | openssl sha256
openssl pkey -in tls-demo/certs/tls-demo.key -pubout | openssl sha256
```

The two hashes must match.

**Step 5: Restart the TLS demo service**

```bash
docker compose restart tls-demo
```

**Step 6: Refresh the x509 exporter**

The exporter uses a single-file read-only certificate bind mount. Restart it after replacing the certificate file so it reads the updated file.

```bash
docker compose restart x509-exporter
```

**Step 7: Verify HTTPS connectivity**

```bash
curl -k https://localhost:8443
```

Expected response:

```text
TLS Certificate Monitoring Lab is Working!
```

**Step 8: Verify x509 exporter metrics**

```bash
curl -s http://localhost:9793/metrics | grep x509_cert_not_after
```

**Step 9: Verify Prometheus**

Run:

```promql
x509_cert_not_after
```

Confirm that the timestamp reflects the renewed certificate.

**Expected recovery:**

- New certificate and matching private key are installed.
- Private-key permissions are restricted.
- HTTPS connectivity works.
- x509 exporter detects the updated certificate.
- Prometheus receives the new expiry timestamp.
- The relevant expiry alert resolves after evaluation.

Important: This self-signed certificate procedure is for lab testing only. Production certificates must be issued and renewed through an approved certificate authority and service-owner process.

## 9. Troubleshooting

### Check container status

```bash
docker compose ps
```

### Check service logs

```bash
docker compose logs --tail=50 prometheus
docker compose logs --tail=50 blackbox-exporter
docker compose logs --tail=50 x509-exporter
docker compose logs --tail=50 alertmanager
docker compose logs --tail=50 tls-demo
docker compose logs --tail=50 grafana
docker compose logs --tail=50 mattermost
```

### Test HTTPS endpoint

```bash
curl -k https://localhost:8443
```

### Check certificate details

```bash
openssl x509 -in tls-demo/certs/tls-demo.crt -noout -subject -issuer -dates
```

### Check exporter metrics

```bash
curl -s http://localhost:9793/metrics
```

### Check Prometheus targets

Open:

http://localhost:9090/targets

Confirm that all configured monitoring targets are UP.

### Check Alertmanager

Open:

http://localhost:9093

Inspect firing, suppressed, and resolved alerts.

### Check Mattermost notifications

Open the local Mattermost instance and inspect the `devops-alerts` channel.

Confirm that firing and resolved notifications are delivered.

### Check Grafana dashboard

Open:

http://localhost:3000

Verify that the TLS Certificate Monitoring dashboard is provisioned and its panels display the available Prometheus metrics.

### Validate Prometheus configuration

```bash
docker compose exec prometheus promtool check config /etc/prometheus/prometheus.yml
```

Validate alert rules:

```bash
docker compose exec prometheus promtool check rules /etc/prometheus/certificate-expiry.yml
```

Validate Alertmanager configuration:

```bash
docker compose exec alertmanager amtool check-config /etc/alertmanager/alertmanager.yml
```

## 10. Respond to Expiry and Probe Failure Alerts

1. Identify the affected certificate or endpoint.
2. Check its current expiry date or endpoint health.
3. Identify the certificate owner.
4. Select the approved renewal or recovery procedure.
5. Renew or replace the certificate if required.
6. Verify the new certificate's subject, issuer, and expiry date.
7. Reload or restart the affected service if required.
8. Verify HTTPS connectivity.
9. Confirm updated certificate metrics in Prometheus.
10. Confirm that the relevant alert resolves.
11. Verify the resolved notification in Mattermost.

For a probe failure, also investigate endpoint availability, TLS connectivity, service logs, and network configuration before declaring recovery.

## 11. Restart and Recovery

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

Check logs:

```bash
docker compose logs --tail=50
```

The project uses named Docker volumes for persistent monitoring data. Running `docker compose down` does not normally remove these volumes.

Do not use `docker compose down -v` unless you intentionally want to delete the stored monitoring data.

## 12. Lab Safety and Limitations

- This project uses a self-managed TLS lab certificate.
- No company production servers or private credentials are used.
- TLS verification is disabled only for the self-signed lab endpoint where configured.
- Never commit private keys, webhook URLs, access tokens, or local backups to Git.
- Mattermost notification delivery is configured and verified in the local lab.
- Blackbox Exporter monitors HTTPS endpoint certificates.
- x509-certificate-exporter monitors local certificate files.
- Prometheus evaluates certificate expiry and endpoint failure alerts.
- Alertmanager inhibition reduces duplicate expiry notifications.
- Grafana dashboard and Prometheus datasource provisioning are configured.
- Automated certificate renewal is not implemented.
- Certbot and Vault renewal procedures are documented examples and have not been validated against production infrastructure.
- The Mattermost preview container is intended for local testing, not production deployment.
- All renewal activities must follow the applicable service owner's approval and security procedures.
