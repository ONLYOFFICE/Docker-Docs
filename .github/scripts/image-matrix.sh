#!/usr/bin/env bash
# Print the images of the given groups as a JSON array for a job matrix.
# The list for the 4testing and stable workflows; build.yaml keeps its own.
#
# Usage: image-matrix.sh <group>...      groups: ee, de, utils, balancer
#
# Element: {"group", "edition", "target", "repo"}
#   target   target in docker-bake.hcl
#   repo     image name without the company and the 4testing- prefix

set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "No image groups are selected" >&2
  exit 1
fi

for group in "$@"; do
  case "${group}" in
    ee|de)    edition="-${group}"; targets="docs proxy docservice converter adminpanel" ;;
    utils)    edition="";          targets="example utils" ;;
    balancer) edition="";          targets="balancer" ;;
    *)        echo "Unknown image group: ${group}" >&2; exit 1 ;;
  esac

  for target in ${targets}; do
    # The "docs" target is published as docs-cluster
    name="docs-${target}"
    [ "${target}" != docs ] || name="docs-cluster"

    jq -nc \
      --arg group "${group}" \
      --arg edition "${edition}" \
      --arg target "${target}" \
      --arg repo "${name}${edition}" \
      '{$group, $edition, $target, $repo}'
  done
done | jq -sc .
