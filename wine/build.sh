#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" 1>&2
    exit 1
}

[ $# -eq 1 ] || die "usage: src_dir"

src_dir=$1; shift

checkout()
{
    if [ -d $src_dir ]; then
        return
    fi
    git clone https://github.com/wine-mirror/wine \
        --depth 1 --single-branch --branch wine-8.0 $src_dir
}

build()
{
    pushd $src_dir >&/dev/null
    if [ ! -f .configured ]; then
        export CC=clang
        export CXX=clang++
        ./configure --enable-win64
        touch .configured
    fi
    make -j$(nproc)
    popd >&/dev/null
}

checkout
build
