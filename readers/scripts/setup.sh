#!/usr/bin/env bash
# Build the finished websites from "Building Websites with Drupal".
#
# Usage: bash scripts/setup.sh [core|cms]     (both when you don't say which)
#
# What you need: DDEV, and an internet connection. A website that's already
# there is left alone: use scripts/reset.sh to start over.
#
# What it does, for each website:
#
#   1. makes a DDEV project from sites/<name>/codebase, and runs `composer install`;
#   2. installs Drupal with the book's configuration (`drush site:install --existing-config`);
#   3. adds the book's content, which is a recipe (`drush recipe`);
#   4. saves that as the starting point that scripts/reset.sh goes back to.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

# sed -i works differently on macOS and Linux; this works on both.
replace_in() {
  local file=$1 expression=$2
  sed "$expression" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}

build_site() {
  local name=$1 project dir from=$REPO/sites/$1
  project=$(project_name "$name")
  dir=$BASE/$project
  if [[ -f "$dir/.setup-finished" ]]; then
    echo "$project is already there, in $dir. To start over: bash scripts/reset.sh $name"
    return
  fi
  if [[ -d "$dir" ]]; then
    echo "$dir is there, but it was never finished. Remove it and start again with: bash scripts/reset.sh $name --rebuild" >&2
    exit 1
  fi

  echo "== Building $project. This takes a while."
  mkdir -p "$dir/config"
  cp -R "$from/codebase/." "$dir/"
  cp -R "$from/config" "$dir/config/sync"
  mkdir -p "$dir/book-export"
  cp -R "$from/content" "$dir/book-export/"
  cp "$from"/*.php "$dir/book-export/"
  cp "$from"/*.json "$dir/book-export/" 2>/dev/null || true
  # Files the configuration points to, such as the theme's logo.
  if [[ -d "$from/files" ]]; then
    mkdir -p "$dir/web/sites/default/files"
    cp -R "$from/files/." "$dir/web/sites/default/files/"
  fi

  cd "$dir"
  # The project's own name, so it can't clash with the reader's website.
  { echo "name: $project"; grep -v '^name:' .ddev/config.yaml; } > .ddev/config.yaml.tmp
  mv .ddev/config.yaml.tmp .ddev/config.yaml
  ddev start
  ddev composer install --no-interaction

  chmod u+w web/sites/default web/sites/default/settings.php
  if ! grep -q "config/sync" web/sites/default/settings.php; then
    cat >> web/sites/default/settings.php <<'SETTINGS'

// The book's configuration, installed with drush site:install --existing-config.
$settings['config_sync_directory'] = '../config/sync';
SETTINGS
  fi

  # Drupal can't install the Standard profile from existing configuration. The
  # book's configuration has everything Standard sets up, so Minimal will do.
  if grep -q "^profile: standard" config/sync/core.extension.yml; then
    replace_in config/sync/core.extension.yml 's/^profile: standard$/profile: minimal/; s/^  standard: 1000$/  minimal: 1000/'
  fi
  # On the Drupal CMS website, the installer reports hundreds of "errors" that
  # aren't: forms it replaced while importing the configuration. Hide those.
  ddev drush site:install --existing-config -y --account-name=admin --account-pass=12345 2>&1 \
    | { grep -v 'Deleted and replaced configuration entity' || true; }
  ddev drush user:role:add administrator admin
  ddev drush recipe ../book-export/content
  # What a recipe can't bring, such as the photos' focal points.
  ddev drush php:script book-export/after-import.php -- /var/www/html/book-export
  # The addresses of the Spanish pages.
  if ddev drush pm:list --status=enabled --field=name 2>/dev/null | grep -qx pathauto; then
    ddev drush pathauto:aliases-generate update all
  fi
  # An empty log, without the installer's messages.
  ddev drush watchdog:delete all -y >/dev/null 2>&1 || true
  ddev drush cache:rebuild

  # The starting point for reset.sh: the database and the uploaded files.
  ddev snapshot --name=start
  ddev exec tar -czf book-export/files.tar.gz -C web/sites/default/files \
    --exclude=./css --exclude=./js --exclude=./php --exclude=./styles .
  touch .setup-finished
  cd "$REPO"
  echo
  echo "Ready: $(ddev describe "$project" -j | sed -n 's/.*"primary_url": *"\([^"]*\)".*/\1/p' | head -1)"
  echo "Log in with the username admin and the password 12345."
}

case "${1:-both}" in
  core|cms) need_ddev; build_site "$1" ;;
  both) need_ddev; build_site core; build_site cms ;;
  *) echo "Usage: bash scripts/setup.sh [core|cms]" >&2; exit 1 ;;
esac
