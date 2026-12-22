<?php

/**
 * @file
 * Finishes a site rebuilt from sites/<name>/ (see tools/export-sites.sh).
 *
 * Run inside the rebuilt site, after its content recipe:
 *
 *   ddev drush php:script <export folder>/after-import.php -- <export folder>
 *
 * Puts back what the import can't bring:
 * - Focal Point's crops, from focal-points.json (absolute x and y on each
 *   image, by the file's UUID).
 * - Translations of Canvas page and content templates, from
 *   canvas-translations.json (language code, then configuration name). They
 *   hold only the translated inputs, and site:install --existing-config can
 *   save them as plain configuration, which Canvas's schema check refuses
 *   (see tools/export-sites.sh). Saved here as language overrides, the way
 *   config:import saves them on a running site.
 */

declare(strict_types=1);

$dir = array_shift($extra) ?? '';
$points_file = "$dir/focal-points.json";
if (is_file($points_file) && \Drupal::hasService('focal_point.manager')) {
  $crop_type = \Drupal::config('focal_point.settings')->get('crop_type');
  $manager = \Drupal::service('focal_point.manager');
  $files = \Drupal::entityTypeManager()->getStorage('file');
  $count = 0;
  foreach (json_decode(file_get_contents($points_file), TRUE) as $uuid => $point) {
    $file = $files->loadByProperties(['uuid' => $uuid]);
    if ($file = reset($file)) {
      $crop = $manager->getCropEntity($file, $crop_type);
      $crop->set('x', $point['x']);
      $crop->set('y', $point['y']);
      $crop->save();
      $count++;
    }
  }
  echo "Focal points: $count\n";
}

$translations_file = "$dir/canvas-translations.json";
if (is_file($translations_file) && \Drupal::hasService('language.config_factory_override')) {
  $override = \Drupal::service('language.config_factory_override');
  // Also into the sync folder, so config:status shows no difference and a
  // later config:import doesn't delete them.
  $sync = \Drupal::service('config.storage.sync');
  $count = 0;
  foreach (json_decode(file_get_contents($translations_file), TRUE) as $langcode => $configs) {
    foreach ($configs as $name => $data) {
      $override->getOverride($langcode, $name)->setData($data)->save();
      $sync->createCollection("language.$langcode")->write($name, $data);
      $count++;
    }
  }
  echo "Canvas template translations: $count\n";
}
