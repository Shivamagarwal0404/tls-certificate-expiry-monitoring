# TLS Certificate Expiry Monitoring

A Docker-based lab project that monitors TLS certificate expiry using Prometheus and Blackbox Exporter, triggers expiry alerts through Alertmanager, and visualizes certificate health in Grafana.

## 1. Project Overview

Expired TLS certificates can cause service interruptions, failed API requests, and broken secure connections.

This project demonstrates how to monitor TLS certificate expiry and alert engineers before certificates expire.

All endpoints and certificate records are fictional lab examples. This project runs in a personal Ubuntu and Docker environment.

## 2. Architecture

```text
             TLS Demo (Nginx HTTPS)
                       |
                       v
                Blackbox Exporter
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

                Grafana Dashboard
                       |
                       v
                Visual Monitoring
