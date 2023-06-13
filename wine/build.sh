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

    echo "clone wine at version $wine_version"
    git clone https://github.com/wine-mirror/wine \
        --depth 1 --single-branch --branch $wine_version $src_dir
}

compiler_config()
{
    cat << EOF
$(sha1sum $(which clang))
$(clang --version)
EOF
}

build()
{
    pushd $src_dir >&/dev/null

    touch .compiler_config
    local new_compiler=0
    diff .compiler_config <(compiler_config) || new_compiler=1

    if [ ! -f .configured ] || [ $new_compiler -eq 1 ]; then
        rm -f .configured
        git clean -ffdx
        compiler_config > .compiler_config

        local cc="ccache clang"
        # on arm64, do not use register x18 (ignored on x64)
        # this was broken with wine 8.10 with this commit:
        # https://github.com/wine-mirror/wine/commit/56cfbf6b860b46768eeae60eef7dfe0a988c4df3
        # More links:
        # https://bugs.winehq.org/show_bug.cgi?id=38780
        # https://github.com/wine-mirror/wine/commit/7f088b0b1387a3b54c438b839046afadf7948ef5
        local cflags="-ffixed-x18 -Wno-unused-command-line-argument"
        $cc --version
        ./configure CFLAGS="$cflags" CC="$cc" x86_64_CC="$cc" aarch64_CC="$cc" \
            --enable-win64 --without-x --without-freetype --disable-tests \
            --without-unwind \
            --prefix=/usr
        touch .configured
    fi
    make -j$(nproc)
    popd >&/dev/null
}

checkout
build
