#!/usr/bin/env bash
# Put a finished website back as it was when scripts/setup.sh built it.
#
# Usage: bash scripts/reset.sh core|cms [--rebuild]
#
# Without --rebuild, this puts the content, the settings and the uploaded files
# back, which takes less than a minute. It doesn't touch the code.
#
# With --rebuild, it removes the whole website, code and all, and builds it
# again. Only the websites setup.sh builds are touched, never your own.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

usage() { echo "Usage: bash scripts/reset.sh core|cms [--rebuild]" >&2; exit 1; }
[[ $# -ge 1 && $# -le 2 ]] || usage
name=$1
project=$(project_name "$name") || usage
[[ $# -eq 1 || "$2" == "--rebuild" ]] || usage
dir=$BASE/$project
need_ddev

if [[ ! -d "$dir" ]]; then
  echo "$project isn't there yet. Build it with: bash scripts/setup.sh $name" >&2
  exit 1
fi

if [[ "${2:-}" == "--rebuild" ]]; then
  echo "This removes $dir with everything in it, and builds the website again."
  read -r -p "Type yes to go on: " answer
  if [[ "$answer" != "yes" ]]; then
    echo "Nothing was changed."
    exit 1
  fi
  # Only if DDEV's project with this name is really the one in this folder.
  if (cd "$dir" && ddev describe >/dev/null 2>&1); then
    (cd "$dir" && ddev delete --omit-snapshot --yes)
  fi
  chmod -R u+w "$dir"
  rm -rf "$dir"
  exec bash "$REPO/scripts/setup.sh" "$name"
fi

if [[ ! -f "$dir/.setup-finished" ]]; then
  echo "$project was never finished. Build it again with: bash scripts/reset.sh $name --rebuild" >&2
  exit 1
fi
cd "$dir"
ddev start
ddev snapshot restore start
ddev exec tar -xzf book-export/files.tar.gz -C web/sites/default/files
ddev drush cache:rebuild
echo "$project is back to how it was when you built it."
