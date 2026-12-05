#!/usr/bin/env bash
set -euo pipefail

base="${1:-}"
head="${2:-HEAD}"

all_projects() {
  find projects -mindepth 2 -maxdepth 2 -name terraform.tfvars 2>/dev/null | cut -d/ -f2 | sort -u
}

if [ -z "$base" ] || [ "$base" = "0000000000000000000000000000000000000000" ] || [ "${FORCE_ALL:-false}" = "true" ]; then
  changed="config/"
else
  changed="$(git diff --name-only "$base" "$head")"
fi

targets=()

if grep -qE '^(platform/|templates/library|archetypes/|config/)' <<<"$changed"; then
  targets+=("platform")
fi

if grep -qE '^(project/|modules/|archetypes/|templates/stubs/|config/)' <<<"$changed"; then
  while IFS= read -r p; do
    [ -n "$p" ] && targets+=("$p")
  done < <(all_projects)
else
  while IFS= read -r p; do
    [ -n "$p" ] && [ -f "projects/$p/terraform.tfvars" ] && targets+=("$p")
  done < <(grep -E '^projects/[^/]+/' <<<"$changed" | cut -d/ -f2 | sort -u)
fi

if [ ${#targets[@]} -eq 0 ]; then
  echo "[]"
else
  printf '%s\n' "${targets[@]}" | awk '!seen[$0]++' | jq -R . | jq -cs .
fi
