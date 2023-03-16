FROM arm64v8/debian:bullseye

RUN echo "deb-src http://deb.debian.org/debian/ bullseye main" >> /etc/apt/sources.list

RUN apt update && apt build-dep -y wine
# needs make, clang, dlltool (from llvm) and lld
RUN apt update && apt install -y clang build-essential llvm lld
RUN apt update && apt install -y build-essential
RUN apt update && apt install -y wget
RUN apt update && apt install -y git
RUN apt update && apt install -y ccache
RUN apt update && apt install -y gdb htop
