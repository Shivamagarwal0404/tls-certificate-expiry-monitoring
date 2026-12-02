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

mkdir -p "$CERT_DIR"

if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    echo "Existing TLS certificate found. Keeping it."
elif [ ! -e "$CERT_FILE" ] && [ ! -e "$KEY_FILE" ]; then
    echo "Generating self-signed TLS certificate..."

    openssl req -x509 -nodes -newkey rsa:2048 \
        -keyout "$KEY_FILE" \
        -out "$CERT_FILE" \
        -days 30 \
        -subj "/CN=tls-demo" \
        -addext "subjectAltName=DNS:tls-demo"

    chmod 600 "$KEY_FILE"
else
    echo "Error: Certificate and private key are incomplete."
    echo "Check $CERT_DIR before continuing."
    exit 1
fi

echo "Starting TLS Certificate Monitoring Lab..."
docker compose up -d

echo "Setup complete. Services:"
docker compose ps
