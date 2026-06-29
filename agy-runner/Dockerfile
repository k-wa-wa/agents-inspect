FROM ubuntu:22.04

# Avoid prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install essential dependencies:
# - ca-certificates: to register custom CA cert
# - curl: to test HTTPS connection
# - git: agy might require git for workspace analysis
# - nodejs/npm/python3: standard requirements for development environments
RUN apt-get update && apt-get install -y \
    ca-certificates \
    curl \
    git \
    python3 \
    sudo \
    gosu \
    && rm -rf /var/lib/apt/lists/*

# Copy the entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Use entrypoint to setup CA and run as the mapped user
ENTRYPOINT ["/entrypoint.sh"]
