#!/usr/bin/env bash

set -euo pipefail

script_dir=$(dirname $(readlink -f $0))/docker/
$script_dir/run.sh $script_dir/arm64.Dockerfile "$@"
