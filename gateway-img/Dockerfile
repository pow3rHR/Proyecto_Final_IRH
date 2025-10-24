# Imagen base: Debian estable slim
FROM debian:stable

# Evita prompts interactivos durante apt-get install
ENV DEBIAN_FRONTEND=noninteractive

# Actualiza e instala utilidades de red
RUN apt-get update && apt-get install -y --no-install-recommends nano procps \
    iproute2 \
    iputils-ping \
    net-tools \
    nftables \
    tcpdump \
    iperf3 \
    strongswan \
    strongswan-swanctl \
    strongswan-charon \
    openssh-client \
    curl \
    wget \
    jq \
    dnsutils \
    traceroute \
    ethtool \
    socat \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/*

# Establece bash como shell por defecto
CMD ["/bin/bash"]