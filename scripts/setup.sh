#!/usr/bin/env bash
set -eu

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

CERT_DIR="tls-demo/certs"
CERT_FILE="$CERT_DIR/tls-demo.crt"
KEY_FILE="$CERT_DIR/tls-demo.key"

command -v openssl >/dev/null 2>&1 || {
    echo "Error: OpenSSL is required."
    exit 1
}

command -v docker >/dev/null 2>&1 || {
    echo "Error: Docker is required."
    exit 1
}

docker compose version >/dev/null 2>&1 || {
    echo "Error: Docker Compose plugin is required."
    exit 1
}

mkdir -p "$CERT_DIR"


if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    echo "Existing TLS certificate found. Keeping it."
else
    echo "Generating a fresh self-signed TLS certificate..."

    rm -f "$CERT_FILE" "$KEY_FILE"

    openssl req -x509 -nodes -newkey rsa:2048 \
        -keyout "$KEY_FILE" \
        -out "$CERT_FILE" \
        -days 30 \
        -subj "/CN=tls-demo" \
        -addext "subjectAltName=DNS:tls-demo"

    chmod 600 "$KEY_FILE"
fi


WEBHOOK_FILE="alertmanager/mattermost_webhook_url"

if [ ! -f "$WEBHOOK_FILE" ]; then
    echo "Creating local Mattermost webhook placeholder..."

    printf '%s\n' \
        'http://mattermost:8065/hooks/REPLACE_WITH_WEBHOOK_ID' \
        > "$WEBHOOK_FILE"

    if [ "$(id -u)" -eq 0 ]; then
        chown 65534:65534 "$WEBHOOK_FILE"
        chmod 400 "$WEBHOOK_FILE"
    else
        sudo chown 65534:65534 "$WEBHOOK_FILE"
        sudo chmod 400 "$WEBHOOK_FILE"
    fi

    echo "Placeholder created. Configure your Mattermost webhook later."
fi


echo "Starting TLS Certificate Monitoring Lab..."
docker compose up -d

echo "Setup complete. Services:"
docker compose ps
