#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" 1>&2
    exit 1
}

[ $# -ge 2 ] || die "usage: dockerfile cmd [args...]"

dockerfile=$1; shift

image=$(basename $dockerfile .Dockerfile)

# build silently docker container
ret=0
timeout 1 docker build -t $image - < $dockerfile >& /dev/null || ret=$?
if [ $ret -ne 0 ]; then
    docker build -t $image - < $dockerfile
fi

all_id=$(id -G | tr ' ' '\n' | sed -e 's/^/--group-add /g' | tr '\n' ' ')

docker run \
    -it \
    --rm=true \
    -w "$(pwd)" \
    -e USER=$USER \
    -e HOME=$HOME \
    -v $HOME:$HOME \
    -v "$(pwd):$(pwd)" \
    -v /data:/data \
    -v /etc/localtime:/etc/localtime:ro \
    -v /etc/passwd:/etc/passwd:ro \
    -v /etc/group:/etc/group:ro \
    -v /etc/shadow:/etc/shadow:ro \
    -u $UID:"$(id -g)" \
    $all_id \
    $image "$@"
