#!/usr/bin/env bash
# Build and push Docs images. Run from the repository root.
#
# Used by 4testing-build.yml and meant for secure-rebuild as well. A rebuild runs
# the copy from the release tag with the workflow from the default branch, so the
# path of this script, the variables and metadata.json below are a contract: the
# command may change freely, but do not rename or drop them, and do not add
# required ones.
#
# Required variables:
#   COMPANY_NAME
#   IMAGES            space-separated bake targets, e.g. "docs proxy docservice"
#   PRODUCT_EDITION   -ee or -de, empty for example, utils and balancer;
#                     must be set even when empty
#   PACKAGE_VERSION   version of the .rpm package, e.g. 10.0.5-12 or 10.0.5; empty:
#                     the latest public one; must be set even when empty
#   TAG               image tag
#   PLATFORM          one platform or a comma-separated list
#   DS_VERSION_HASH   hash in the static file URLs; must be the same for all
#                     images and platforms of one version
# Optional variables:
#   PREFIX_NAME       image name prefix, e.g. 4testing-
#   PRODUCT_BASEURL   non-public package URL; the public one is used when empty
#   NO_CACHE          true: pull the base images again and build without cache
#
# Result: metadata.json in the current directory, in the "docker buildx bake"
# format: .["<target>"]["containerimage.digest"].

set -euo pipefail

: "${COMPANY_NAME:?}" "${IMAGES:?}" "${PRODUCT_EDITION?}" "${PACKAGE_VERSION?}"
: "${TAG:?}" "${PLATFORM:?}" "${DS_VERSION_HASH:?}"

export COMPANY_NAME PRODUCT_EDITION TAG PLATFORM DS_VERSION_HASH
export PREFIX_NAME="${PREFIX_NAME:-}"
export PRODUCT_BASEURL="${PRODUCT_BASEURL:-}"

# Packages in the non-public storage have the .el7 suffix, the public ones do not
if [ -n "${PRODUCT_BASEURL}" ]; then
  export RELEASE_VERSION="-${PACKAGE_VERSION:?required for the non-public storage}.el7"
else
  export RELEASE_VERSION="${PACKAGE_VERSION:+-${PACKAGE_VERSION}}"
fi

read -r -a TARGETS <<< "${IMAGES}"

CACHE_ARGS=()
if [ "${NO_CACHE:-false}" = true ]; then
  CACHE_ARGS=(--pull --no-cache)
fi

docker buildx bake \
  --file docker-bake.hcl \
  --sbom=true \
  --provenance=mode=max \
  --metadata-file metadata.json \
  "${CACHE_ARGS[@]}" \
  --push \
  "${TARGETS[@]}"
