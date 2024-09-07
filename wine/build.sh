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
script_dir=$(dirname $(readlink -f $0))
patch_dir=$script_dir/patches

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

    pushd $src_dir

    # patch specific versions
    if [ $wine_version == wine-8.10 ]; then
        # https://bugs.winehq.org/show_bug.cgi?id=55051
        for patch in $patch_dir/wine-8.10/*; do
            echo "Apply $patch"
            patch -p1 < $patch
        done
    fi

    if [ $wine_version == wine-8.11 ] ||
       [ $wine_version == wine-8.12 ] ||
       [ $wine_version == wine-8.13 ] ||
       [ $wine_version == wine-8.14 ] ||
       [ $wine_version == wine-8.15 ]
    then
        # https://gitlab.winehq.org/wine/wine/-/commit/ac1761d1dae8bf114a05e28ed6886deba6c2c860
        # This commit compiles wine-preloader as PIE, which segfaults in QEMU
        # Thus, revert this commit
        patch=$patch_dir/wine-8.11/*
        echo "Reverse $patch"
        patch -p1 -R < $patch
    fi

    if [ $wine_version == wine-8.16 ] ||
       [ $wine_version == wine-8.17 ] ||
       [ $wine_version == wine-8.18 ] ||
       [ $wine_version == wine-8.19 ] ||
       [ $wine_version == wine-8.20 ] ||
       [ $wine_version == wine-8.21 ] ||
       [ $wine_version == wine-9.0 ] ||
       [ $wine_version == wine-9.1 ] ||
       [ $wine_version == wine-9.2 ] ||
       [ $wine_version == wine-9.3 ] ||
       [ $wine_version == wine-9.4 ] ||
       [ $wine_version == wine-9.5 ] ||
       [ $wine_version == wine-9.6 ] ||
       [ $wine_version == wine-9.7 ] ||
       [ $wine_version == wine-9.8 ] ||
       [ $wine_version == wine-9.9 ] ||
       [ $wine_version == wine-9.10 ] ||
       [ $wine_version == wine-9.11 ] ||
       [ $wine_version == wine-9.12 ] ||
       [ $wine_version == wine-9.13 ] ||
       [ $wine_version == wine-9.14 ] ||
       [ $wine_version == wine-9.15 ] ||
       [ $wine_version == wine-9.16 ] ||
       [ $wine_version == wine-9.17 ]
    then
        # https://gitlab.winehq.org/wine/wine/-/commit/ac1761d1dae8bf114a05e28ed6886deba6c2c860
        # https://gitlab.winehq.org/wine/wine/-/commit/81f7329f4c5cefb2be4e0badcb52bb9019b5485d
        # same wine-preloader PIE stuff, plus another commit
        patch=$patch_dir/wine-8.16/*
        echo "Reverse $patch"
        patch -p1 -R < $patch
    fi

    echo ----------------------------------------
    git --no-pager diff
    echo ----------------------------------------

    popd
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
        $cc --version
        ./configure CC="$cc" x86_64_CC="$cc" aarch64_CC="$cc" \
            --enable-win64 --disable-tests \
            --without-unwind \
            --prefix=/usr
        touch .configured
    fi
    make -j$(nproc)
    popd >&/dev/null
}

checkout
build
