FROM ubuntu:26.04

ENV DEBIAN_FRONTEND=noninteractive

# Install strongSwan, tshark, tcpdump, and tools
RUN apt-get update -qq && \
    apt-get install -y -qq \
        strongswan \
        strongswan-pki \
        strongswan-swanctl \
        strongswan-libcharon \
        libstrongswan-standard-plugins \
        libcharon-extra-plugins \
        libcharon-extauth-plugins \
        tshark \
        tcpdump \
        iproute2 \
        iputils-ping \
        python3 \
        kmod \
        procps \
        ca-certificates \
        sudo \
    && rm -rf /var/lib/apt/lists/*

# Disable AppArmor for charon-systemd (causes issues in containers)
RUN if [ -f /etc/apparmor.d/usr.sbin.charon-systemd ]; then \
        rm -f /etc/apparmor.d/usr.sbin.charon-systemd; \
    fi

# Disable systemd service (we run charon directly)
RUN systemctl disable strongswan 2>/dev/null || true

# Create working directory
RUN mkdir -p /ipsec-lab/{config,pki,captures,logs,run,scripts}

# Copy configs and scripts
COPY config/ /ipsec-lab/config/
COPY pki/ /ipsec-lab/pki/
COPY scripts/docker-entrypoint.sh /ipsec-lab/scripts/docker-entrypoint.sh
RUN chmod +x /ipsec-lab/scripts/docker-entrypoint.sh

WORKDIR /ipsec-lab

ENTRYPOINT ["/ipsec-lab/scripts/docker-entrypoint.sh"]
CMD ["shell"]
