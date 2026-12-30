#!/usr/bin/env bash
# Check that every 4testing image exists and has both amd64 and arm64, and that
# the release tag is free or already points to the same image (a repeated release).
#
# Usage: check-images.sh <tag> <images> <release tag>
#   images   JSON array from image-matrix.sh
# Required variables: COMPANY_NAME

set -euo pipefail

: "${COMPANY_NAME:?}"
TAG="${1:?}"
IMAGES="${2:?}"
RELEASE_TAG="${3:?}"

ERRORS="$(mktemp)"
trap 'rm -f "${ERRORS}"' EXIT

inspect() {
  docker buildx imagetools inspect "$1" --format '{{json .Manifest}}' 2> "${ERRORS}"
}

failed=0
while read -r repo; do
  image="${COMPANY_NAME}/4testing-${repo}:${TAG}"
  release="${COMPANY_NAME}/${repo}:${RELEASE_TAG}"

  if ! manifest="$(inspect "${image}")"; then
    cat "${ERRORS}" >&2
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
    continue
  fi

  if published="$(inspect "${release}")"; then
    if [ "$(jq -r .digest <<< "${published}")" != "$(jq -r .digest <<< "${manifest}")" ]; then
      echo "::error::${release} is already published from another image, raise the release number"
      failed=1
      continue
    fi
  elif ! grep -qi "not found" "${ERRORS}"; then
    # Not a missing tag but a registry or network error: do not risk overwriting
    cat "${ERRORS}" >&2
    echo "::error::Cannot check whether ${release} exists"
    failed=1
    continue
  fi

  echo "OK: ${image}"
done < <(jq -r '.[].repo' <<< "${IMAGES}")

exit "${failed}"
