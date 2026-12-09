# Build/test environment for Connect IQ (monkeyc + headless simulator).
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      openjdk-17-jre-headless ca-certificates curl unzip openssl xvfb x11-utils imagemagick \
      libwebkit2gtk-4.1-0 libusb-1.0-0 libsm6 libxext6 libxrender1 libgtk-3-0 libjpeg-turbo8 \
      xdotool python3-pil fonts-noto-core tzdata \
    && rm -rf /var/lib/apt/lists/*
# Community SDK manager CLI (lindell/connect-iq-sdk-manager-cli, Apache-2.0), pinned release + checksum check.
ARG CIQ_CLI_VER=0.8.4
RUN cd /tmp && base=https://github.com/lindell/connect-iq-sdk-manager-cli/releases/download/v${CIQ_CLI_VER}  && f=connect-iq-sdk-manager-cli_${CIQ_CLI_VER}_Linux_x86_64.tar.gz  && curl -sSfLO $base/$f && curl -sSfLO $base/checksums.txt  && grep " $f\$" checksums.txt | sha256sum -c -  && tar xzf $f -C /usr/local/bin connect-iq-sdk-manager && rm -f $f checksums.txt
ENV HOME=/root
WORKDIR /work
