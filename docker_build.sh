#!/bin/bash
# Build kytk/l4n-hcppipelines
# Usage:
#   ./docker_build.sh           tag "latest" and today's date (YYMMDD, e.g. 261219)
#   ./docker_build.sh 261220    tag "latest" and the given date
#
# The dated tag is what l4n-BMB pins in "ARG BASE_TAG=" (its CLAUDE.md:
# "latest" would let a rebuild of the base change BMB results silently).
# A dated tag that already exists is therefore only moved after asking.

set -euo pipefail

cd "$(dirname "$0")"

tag=${1:-$(date +%y%m%d)}
if [[ ! "$tag" =~ ^[0-9]{6}$ ]]; then
    echo "ERROR: the tag must be a date like 261219 (got '$tag')" >&2
    exit 1
fi

image=kytk/l4n-hcppipelines
if docker image inspect "$image:$tag" >/dev/null 2>&1; then
    echo "WARNING: $image:$tag already exists ($(docker image inspect -f '{{.Id}}' "$image:$tag" | cut -c8-19))."
    echo "         l4n-BMB may be built on it; the tag will point to the new build."
    read -r -p "Overwrite it? [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 1; }
fi

echo "Tags: $image:latest, $image:$tag"

# UBUNTU_MIRROR=auto: build/apt/apt-mirror.sh tries mirrors in Japan in
# order and falls back to archive.ubuntu.com (LOG.md 21)
docker build --progress=plain \
  --build-arg UBUNTU_MIRROR=auto \
  -t "$image:latest" \
  -t "$image:$tag" . 2>&1 | tee build.log
