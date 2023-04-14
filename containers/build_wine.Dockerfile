ARG debian_arch=debian_arch_build_arg_must_be_set

FROM $debian_arch/debian:bullseye

ENV CLANG_VERSION=15

RUN apt update && apt install -y wget ca-certificates gpg
RUN echo "deb http://apt.llvm.org/bullseye/ llvm-toolchain-bullseye-${CLANG_VERSION} main" >> /etc/apt/sources.list
RUN wget -O - https://apt.llvm.org/llvm-snapshot.gpg.key | apt-key add -

# needs make, clang, dlltool (from llvm) and lld
RUN apt update && apt install -y clang-${CLANG_VERSION} llvm-${CLANG_VERSION} lld-${CLANG_VERSION}
RUN apt update && apt install -y build-essential
RUN apt update && apt install -y wget
RUN apt update && apt install -y git
RUN apt update && apt install -y ccache
RUN apt update && apt install -y gdb htop

# link latest clang as clang
RUN ln -sf /usr/bin/clang-${CLANG_VERSION} /usr/bin/clang

# adds deps for msvc-wine
RUN apt update && apt install -y python3 msitools python3-simplejson python3-six ca-certificates winbind

# wine dependencies: https://wiki.winehq.org/Building_Wine
RUN apt update && apt install -y flex bison \
    libkrb5-dev libgnutls28-dev

# libunwind
RUN apt update && apt install -y autoconf libtool
env LIBUNWIND_VERSION=v1.7.0-rc2
RUN cd /tmp && \
    git clone https://github.com/libunwind/libunwind --single-branch --branch ${LIBUNWIND_VERSION} libunwind && \
    cd libunwind && \
    autoreconf -i && ./configure --prefix=/usr/ && make -j$(nproc) && make install && \
    rm -rf /tmp/*
