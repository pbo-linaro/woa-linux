#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" >&2
    exit 1
}

[ $# -ge 2 ] || die "usage: arch cmd [args...]"

arch=$1; shift

debian_arch=bad
case $arch in
    x64) debian_arch=amd64;;
    arm64) debian_arch=arm64v8;;
    *) die "unknown arch $arch";;
esac

script_dir=$(dirname $(readlink -f $0))
build_dir=$script_dir/../build
dockerfile=$build_dir/woa-linux-$arch.Dockerfile
mkdir -p $build_dir
# replace FROM debian by FROM $debian_arch/debian
cat $script_dir/build.Dockerfile |
    sed -e "s#FROM debian#FROM $debian_arch/debian#" > $dockerfile
$script_dir/run_dockerfile.sh $dockerfile "$@"
