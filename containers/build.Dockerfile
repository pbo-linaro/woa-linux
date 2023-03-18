FROM debian:bullseye

RUN echo "deb-src http://deb.debian.org/debian/ bullseye main" >> /etc/apt/sources.list

ENV CLANG_VERSION=15

RUN apt update && apt install -y wget ca-certificates gpg
RUN echo "deb http://apt.llvm.org/bullseye/ llvm-toolchain-bullseye-${CLANG_VERSION} main" >> /etc/apt/sources.list
RUN wget -O - https://apt.llvm.org/llvm-snapshot.gpg.key | apt-key add -

RUN apt update && apt build-dep -y wine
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
