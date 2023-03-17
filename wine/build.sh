#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" 1>&2
    exit 1
}

[ $# -eq 2 ] || die "usage: src_dir wine_version"

src_dir=$1; shift
wine_version=$1; shift

checkout()
{
    if [ -d $src_dir ]; then
        return
    fi

    # detect if version is 8.0, and replace by wine-8.0
    if [[ $wine_version =~ [0-9] ]]; then
        wine_version=wine-$wine_version
    fi

    echo "clone wine-$wine_version"
    git clone https://github.com/wine-mirror/wine \
        --depth 1 --single-branch --branch $wine_version $src_dir
}

build()
{
    pushd $src_dir >&/dev/null
    if [ ! -f .configured ]; then
        cc="ccache clang"
        debug="-g -Og"
        ./configure \
            CC="$cc" x86_64_CC="$cc" aarch64_CC="$cc" \
            CFLAGS="$debug" CROSSCFLAGS="$debug" \
            --enable-win64
        touch .configured
    fi
    make -j$(nproc)
    popd >&/dev/null
}

checkout
build
