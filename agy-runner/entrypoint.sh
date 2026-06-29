#!/usr/bin/env bash
set -e

# Setup Custom Root CA
if [ -f /certs/ca.crt ]; then
  echo "Installing Custom Root CA..."
  cp /certs/ca.crt /usr/local/share/ca-certificates/custom-ca.crt
  update-ca-certificates
else
  echo "WARNING: /certs/ca.crt not found! SSL verification may fail."
fi

# Run the provided command or bash directly as root
if [ "$#" -eq 0 ]; then
  exec /bin/bash
else
  exec "$@"
fi
