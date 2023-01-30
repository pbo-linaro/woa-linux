#!/usr/bin/env bash

set -euo pipefail

die()
{
    echo "$@" 1>&2
    exit 1
}

[ $# -ge 2 ] || die "usage: wine_dir cmd [args...]"

wine_dir=$1; shift

export WINEPREFIX=$wine_dir/prefix/
export PATH=$wine_dir:$PATH
"$@"
