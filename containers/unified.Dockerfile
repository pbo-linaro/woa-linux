FROM woa-linux-base-arm64 AS rootfs-arm64

ARG WINE_VERSION=WINE_VERSION_must_be_set

# build wine-arm64 and install it
RUN cd /tmp && git clone https://gitlab.com/Linaro/windowsonarm/woa-linux && \
    cd woa-linux && \
    CCACHE_DISABLE=1 ./wine/build.sh /tmp/wine-${WINE_VERSION} ${WINE_VERSION} && \
    cd /tmp/wine-${WINE_VERSION} && \
    make -j$(nproc) install && \
    rm -rf /tmp/*

# reduce image size
RUN apt purge -y llvm-* clang-* libclang-* libLLVM* && \
    apt autoremove -y && apt clean

################################################################################

FROM amd64/debian:bookworm AS image

# get rootfs from previous stage
COPY --from=rootfs-arm64 / /opt/wine-arm64

# we use qemu for emulation
RUN apt update && apt install -y qemu-user
# make aarch64 loader accessible from /lib
RUN mv /opt/wine-arm64/lib/ld-linux-aarch64.so.1 /lib/
RUN mv /opt/wine-arm64/lib/aarch64-linux-gnu/* /opt/wine-arm64/usr/lib/aarch64-linux-gnu
# make libraries accessible from (/usr)/lib/aarch64-linux-gnu
# symlinks from /opt/wine-arm64/*/lib point to it
# /lib and /usr/lib are unified on debian bookworm
RUN ln -s /opt/wine-arm64/usr/lib/aarch64-linux-gnu /usr/lib/

# create wine-arm64 wrapper
# add all arm64 libraries on LD_LIBRARY_PATH
# silence winedebug and set default prefix
RUN echo '#!/usr/bin/env bash' > /usr/bin/wine-arm64 && \
    echo 'export WINEPREFIX=${WINEPREFIX:-/opt/wine-arm64/wine-prefix}' >> /usr/bin/wine-arm64 && \
    echo 'export WINEDEBUG=${WINEDEBUG:--all}' >> /usr/bin/wine-arm64 && \
    echo 'export LD_LIBRARY_PATH=/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu:/opt/wine-arm64/usr/lib' >> /usr/bin/wine-arm64 && \
    echo 'qemu-aarch64 /opt/wine-arm64/usr/bin/wine "$@"' >> /usr/bin/wine-arm64 && \
    chmod +x /usr/bin/wine-arm64

RUN apt update && apt install -y procps
# create wineprefix, and wait for wineserver end, to avoid corrupting prefix
RUN wine-arm64 wineboot --init && \
    while pgrep wineserver > /dev/null; do\
        echo "wait for wineserver to finish";\
        sleep 1;\
    done

# add some tools in published image
RUN apt update && apt install -y \
    wget \
    unzip \
    curl \
    coreutils \
    git \
    python3 \
    rsync \
    ncdu

################################################################################

# test python arm64 works with wine-arm64
RUN cd /tmp && \
    wget -q https://www.nuget.org/api/v2/package/pythonarm64/3.11.3 -O python.zip && \
    unzip -q python.zip &&\
    wine-arm64 tools/python.exe -c 'print("Hello World from python", file=open("result", "w"))' &&\
    echo "Hello World from python" > expected &&\
    diff --strip-trailing-cr expected result &&\
    rm -rf /tmp/*

################################################################################

# squash final image (do not use scratch to force correct architecture)
FROM amd64/debian:bullseye
COPY --from=image / /

CMD bash
