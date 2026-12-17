#!/usr/bin/env bash
# Copies this template's files into an existing repository.
#
#   curl -fsSL https://raw.githubusercontent.com/nikolozlortkipa/repo-template/main/.github/scripts/sync-template.sh | bash
#   .github/scripts/sync-template.sh [--force]
#
# Existing files are kept unless you pass --force. Run it from the target repo's root.
# Set TEMPLATE_REPO=owner/repo to sync from a different template.
set -euo pipefail

template="${TEMPLATE_REPO:-nikolozlortkipa/repo-template}"
force=false
[[ "${1:-}" == "--force" ]] && force=true

root=$(git rev-parse --show-toplevel)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL "https://codeload.github.com/$template/tar.gz/refs/heads/main" | tar -xz -C "$tmp" --strip-components=1

# Files that belong to the template repo itself, not to projects.
skip='^(README\.md|LICENSE)$'

cd "$tmp"
find . -type f ! -path './.git/*' | sed 's|^\./||' | sort | while read -r file; do
  [[ "$file" =~ $skip ]] && continue
  dest="$root/$file"
  if [[ -e "$dest" ]] && ! $force; then
    if cmp -s "$file" "$dest"; then echo "same     $file"; else echo "kept     $file (differs; use --force to overwrite)"; fi
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp -p "$file" "$dest"
  echo "copied   $file"
done

echo
echo "Next: fill in the 'This project' section of AGENTS.md, check .github/CODEOWNERS,"
echo "then run .github/scripts/setup-repo.sh to apply the repository settings."
