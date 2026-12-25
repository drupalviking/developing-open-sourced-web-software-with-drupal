# Shared by setup.sh and reset.sh. Not a script to run.

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# Where the websites are built. Change it with BASE=/some/folder.
BASE=${BASE:-$REPO/built-sites}

project_name() {
  case "$1" in
    core) echo lens-and-trail-finished ;;
    cms) echo lens-and-trail-cms-finished ;;
    *) return 1 ;;
  esac
}

need_ddev() {
  if ! command -v ddev >/dev/null; then
    echo "This script needs DDEV. Chapter 4 of the book shows how to install it, or see https://ddev.com." >&2
    exit 1
  fi
}
