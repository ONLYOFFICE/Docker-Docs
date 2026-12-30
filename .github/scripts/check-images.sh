#!/usr/bin/env bash
# Check that every 4testing image exists and has both amd64 and arm64.
#
# Usage: check-images.sh <tag> <images>
#   images   JSON array from image-matrix.sh
# Required variables: COMPANY_NAME

set -euo pipefail

: "${COMPANY_NAME:?}"
TAG="${1:?}"
IMAGES="${2:?}"

failed=0
while read -r repo; do
  image="${COMPANY_NAME}/4testing-${repo}:${TAG}"

  if ! manifest="$(docker buildx imagetools inspect --raw "${image}")"; then
    echo "::error::${image} is not available"
    failed=1
    continue
  fi

  missing="$(jq -r '
    ["amd64", "arm64"] - [.manifests[]?.platform.architecture] | join(", ")
  ' <<< "${manifest}")"
  if [ -n "${missing}" ]; then
    echo "::error::${image} has no ${missing}"
    failed=1
  else
    echo "OK: ${image}"
  fi
done < <(jq -r '.[].repo' <<< "${IMAGES}")

exit "${failed}"
