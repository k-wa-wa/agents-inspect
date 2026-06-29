#!/usr/bin/env bash
set -euo pipefail

# Work dir
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

echo "Generating Certificates..."

# 1. Generate Private Key for CA
openssl genrsa -out ca.key 4096

# 2. Generate Root Certificate
openssl req -x509 -new -nodes -key ca.key -sha256 -days 3650 \
  -subj "/C=JP/ST=Tokyo/L=Minato/O=DummyCA/CN=Dummy Root CA" \
  -out ca.crt

# 3. Generate Private Key for Server
openssl genrsa -out server.key 2048

# 4. Create configuration file for the server certificate with SANs
cat > server.ext << EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = generativelanguage.googleapis.com
DNS.2 = api.openai.com
DNS.3 = api.anthropic.com
DNS.4 = localhost
EOF

# 5. Generate CSR (Certificate Signing Request)
openssl req -new -key server.key \
  -subj "/C=JP/ST=Tokyo/L=Minato/O=DummyAI/CN=generativelanguage.googleapis.com" \
  -out server.csr

# 6. Sign the server CSR with CA private key and generate server cert
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out server.crt -days 365 -sha256 -extfile server.ext

echo "Certificates generated successfully in certs/ directory."
