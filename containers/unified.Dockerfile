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

# make aarch64 loader accessible from /lib
RUN mv /opt/wine-arm64/lib/ld-linux-aarch64.so.1 /lib/
RUN mv /opt/wine-arm64/lib/aarch64-linux-gnu/* /opt/wine-arm64/usr/lib/aarch64-linux-gnu
# make libraries accessible from (/usr)/lib/aarch64-linux-gnu
# symlinks from /opt/wine-arm64/*/lib point to it
# /lib and /usr/lib are unified on debian bookworm
RUN ln -s /opt/wine-arm64/usr/lib/aarch64-linux-gnu /usr/lib/

# we use qemu for emulation (qemu-user segfaults, so use static one)
# get prebuilt version, so we can update it easily later
RUN apt update && apt install -y wget
RUN cd /usr/bin &&\
    QEMU_VERSION=7.2.0-1 &&\
    wget -q https://github.com/multiarch/qemu-user-static/releases/download/v${QEMU_VERSION}/qemu-aarch64-static &&\
    chmod +x qemu-aarch64-static

# Create wrappers for wine binaries.
# Need to call them using qemu to not rely on binfmt.
# This is very slow on linux-arm64, as qemu-x64 and qemu-aarch64 stack.
# So, allow user to bypass this by setting WINE_NO_EMULATOR=1
RUN cd /opt/wine-arm64/usr/bin &&\
    for bin in wine wineserver wine-preloader; do\
        mv $bin $bin.bin &&\
        echo '#!/usr/bin/env bash' > $bin &&\
        echo "export LD_LIBRARY_PATH=/usr/lib/aarch64-linux-gnu:/opt/wine-arm64/usr/lib" >> $bin &&\
        echo 'emulator=qemu-aarch64-static' >> $bin &&\
        echo '[ "$WINE_NO_EMULATOR" == "1" ] && emulator=' >> $bin &&\
        echo '$emulator'" /opt/wine-arm64/usr/bin/$bin.bin "'"$@"' >> $bin &&\
        chmod +x $bin;\
    done

# create wine-arm64 wrapper
# silence winedebug and set default prefix
RUN echo '#!/usr/bin/env bash' > /usr/bin/wine-arm64 && \
    echo 'export WINEPREFIX=${WINEPREFIX:-/opt/wine-arm64/wine-prefix}' >> /usr/bin/wine-arm64 && \
    echo 'export WINEDEBUG=${WINEDEBUG:--all}' >> /usr/bin/wine-arm64 && \
    echo '/opt/wine-arm64/usr/bin/wine "$@"' >> /usr/bin/wine-arm64 && \
    chmod +x /usr/bin/wine-arm64

RUN apt update && apt install -y procps
# create wineprefix, and wait for wineserver end, to avoid corrupting prefix
RUN WINE_NO_EMULATOR=1 wine-arm64 cmd /c 'echo init wine prefix' && \
    while pgrep wineserver > /dev/null; do\
        echo "wait for wineserver to finish";\
        sleep 1;\
    done

################################################################################

# add some tools in published image
RUN apt update && apt install -y \
    unzip \
    curl \
    coreutils \
    git \
    python3 \
    rsync \
    file \
    xz-utils \
    ncdu

################################################################################

# test python arm64 works with wine-arm64
RUN cd /tmp && \
    wget -q https://www.nuget.org/api/v2/package/pythonarm64/3.11.3 -O python.zip && \
    unzip -q python.zip &&\
    WINE_NO_EMULATOR=1 wine-arm64 tools/python.exe -c 'print("Hello World from python", file=open("result", "w"))' &&\
    echo "Hello World from python" > expected &&\
    diff --strip-trailing-cr expected result &&\
    rm -rf /tmp/*

################################################################################

# squash final image (do not use scratch to force correct architecture)
FROM amd64/debian:bullseye
COPY --from=image / /

CMD bash
