#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" >&2
    exit 1
}

[ $# -ge 2 ] || die "usage: arch cmd [args...]
arch: x64 | arm64"

arch=$1; shift

debian_arch=
case $arch in
    x64) debian_arch=amd64;;
    arm64) debian_arch=arm64v8;;
    *) die "unknown arch $arch (should be x64 or arm64)";;
esac

script_dir=$(dirname $(readlink -f $0))
image=woa-linux-$arch
dockerfile=$script_dir/build_wine.Dockerfile

# build silently docker container
build_args="--build-arg debian_arch=$debian_arch -t $image"
ret=0
timeout 1 docker build $build_args - < $dockerfile >& /dev/null || ret=$?
if [ $ret -ne 0 ]; then
    docker build $build_args - < $dockerfile
fi

# run container
all_id=$(id -G | tr ' ' '\n' | sed -e 's/^/--group-add /g' | tr '\n' ' ')
docker run \
    -it \
    --rm=true \
    -w "$(pwd)" \
    -e USER=$USER \
    -e HOME=$HOME \
    -v $HOME:$HOME \
    -v "$(pwd):$(pwd)" \
    -v /etc/localtime:/etc/localtime:ro \
    -v /etc/passwd:/etc/passwd:ro \
    -v /etc/group:/etc/group:ro \
    -v /etc/shadow:/etc/shadow:ro \
    -u $UID:"$(id -g)" \
    $all_id \
    $image "$@"
