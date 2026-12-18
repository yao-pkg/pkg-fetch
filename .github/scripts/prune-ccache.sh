#!/usr/bin/env bash
# Deletes this ref's ccache entries under $CACHE_KEY_PREFIX that are older than $CACHE_KEY,
# keeping one entry per arch/version so the macOS caches stay under the repo cache limit.
set -euo pipefail

: "${CACHE_KEY:?}" "${CACHE_KEY_PREFIX:?}" "${GITHUB_REPOSITORY:?}" "${GITHUB_REF:?}"

entries=$(gh cache list --repo "$GITHUB_REPOSITORY" --ref "$GITHUB_REF" --key "$CACHE_KEY_PREFIX" --limit 100 --json key,createdAt)
# cache/save only warns when the upload fails, so check ours exists before deleting
mine=$(jq -r '.[] | select(.key == env.CACHE_KEY) | .createdAt | sub("\\.[0-9]+"; "")' <<< "$entries")
if [ -z "$mine" ]; then
  echo "::warning::$CACHE_KEY is not in the cache list, keeping older entries"
  exit 0
fi
# delete only entries created strictly before ours (to the second; ISO strings compare
# in time order), so of two overlapping runs the older never deletes the newer's entry
jq -r --arg mine "$mine" '.[] | select((.createdAt | sub("\\.[0-9]+"; "")) < $mine) | .key' <<< "$entries" |
  while read -r key; do gh cache delete --repo "$GITHUB_REPOSITORY" --ref "$GITHUB_REF" "$key"; done
