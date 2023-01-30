#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" 1>&2
    exit 1
}

[ $# -ge 2 ] || die "usage: arch cmd [args...]
arch: x64 or arm64"

arch=$1; shift
script_dir=$(dirname $(readlink -f $0))

case $arch in
    x64|arm64) ;;
    *) die "unknown architecture $arch" ;;
esac

wine_dir=$script_dir/build/wine_$arch/
mkdir -p $wine_dir
wine_src=$wine_dir/src/

$script_dir/containers/$arch.sh $script_dir/wine/build.sh $wine_src
$script_dir/containers/$arch.sh $script_dir/wine/run.sh $wine_src "$@"
