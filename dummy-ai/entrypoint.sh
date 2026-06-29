#!/usr/bin/env bash
set -euo pipefail

# Dir containing certs
CERT_DIR="/certs"
mkdir -p "$CERT_DIR"

# Bypass Docker DNS inside this container to talk directly to the real Google/AI backends
echo "Writing real IP configurations to /etc/hosts..."
echo "34.54.84.110 antigravity-unleash.goog" >> /etc/hosts
echo "216.239.32.223 daily-cloudcode-pa.googleapis.com" >> /etc/hosts
echo "142.250.23.95 www.googleapis.com" >> /etc/hosts
echo "216.239.32.223 aiplatform.googleapis.com" >> /etc/hosts
echo "216.239.32.223 generativelanguage.googleapis.com" >> /etc/hosts
echo "104.18.7.192 api.openai.com" >> /etc/hosts
echo "104.18.23.159 api.anthropic.com" >> /etc/hosts

if [[ ! -f "$CERT_DIR/server.crt" || ! -f "$CERT_DIR/server.key" || ! -f "$CERT_DIR/ca.crt" ]]; then
  echo "Certificates not found. Generating self-signed certificates..."
  
  # 1. CA key & cert
  openssl genrsa -out "$CERT_DIR/ca.key" 4096
  openssl req -x509 -new -nodes -key "$CERT_DIR/ca.key" -sha256 -days 3650 \
    -subj "/C=JP/ST=Tokyo/L=Minato/O=DummyCA/CN=Dummy Root CA" \
    -out "$CERT_DIR/ca.crt"

  # 2. Server key
  openssl genrsa -out "$CERT_DIR/server.key" 2048

  # 3. Create SAN config
  cat > /tmp/server.ext << EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = generativelanguage.googleapis.com
DNS.2 = api.openai.com
DNS.3 = api.anthropic.com
DNS.4 = localhost
DNS.5 = antigravity-unleash.goog
DNS.6 = www.googleapis.com
DNS.7 = aiplatform.googleapis.com
DNS.8 = 00aicode.googleapis.com
DNS.9 = businessaicode.googleapis.com
DNS.10 = cloudcode-pa.googleapis.com
DNS.11 = s-aiplatform.googleapis.com
DNS.12 = daily-cloudcode-pa.googleapis.com
EOF

  # 4. Generate CSR
  openssl req -new -key "$CERT_DIR/server.key" \
    -subj "/C=JP/ST=Tokyo/L=Minato/O=DummyAI/CN=generativelanguage.googleapis.com" \
    -out /tmp/server.csr

  # 5. Sign the CSR with CA key
  openssl x509 -req -in /tmp/server.csr -CA "$CERT_DIR/ca.crt" -CAkey "$CERT_DIR/ca.key" -CAcreateserial \
    -out "$CERT_DIR/server.crt" -days 365 -sha256 -extfile /tmp/server.ext
    
  echo "Certificates generated successfully."
else
  echo "Existing certificates found. Skipping generation."
fi

# Run the Flask application
python /app/server.py
