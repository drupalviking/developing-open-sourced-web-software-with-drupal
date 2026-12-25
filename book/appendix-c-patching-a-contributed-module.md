# Appendix C: Patching a Contributed Module

Sooner or later, a module you need doesn't quite work. Maybe it has a bug, maybe it doesn't support your version of Drupal yet. Very often someone has already found the problem, and posted a fix in the module's issue queue (*Where Next?* shows how the queue works), but the maintainers haven't made a release with it yet. This appendix shows how to use such a fix on your site, safely, until the release comes. Our example is a true one. When we built the club's search (Chapter 22), a few weeks before Drupal 12 came out, Search API and Search API Autocomplete weren't ready for it, and we needed three fixes. Both modules have had releases with those fixes since, so you don't need them today, and that makes them a good example: we can follow a patch from the day we added it to the day we took it out.

The one rule: **never change a module's files by hand.** Composer put them there, and Composer replaces them the next time you update, or when a colleague runs `composer install` on another computer. Your change would be gone, without a word. Instead, you tell Composer about the change, and it makes the change for you, every time.

## What a patch is

A *patch* is a file that describes a change to some files: which lines to remove, and which to add. Here's the smallest of our three. Search API's Database Search module said, in its description file, that it supported Drupal 10 and 11, and the patch adds Drupal 12:

`patches/search_api-3630149-db-info.patch` ([source](../examples/search/patches/search_api-3630149-db-info.patch))

```
diff --git a/modules/search_api_db/search_api_db.info.yml b/modules/search_api_db/search_api_db.info.yml
index 488636faae01a3fa7db8c3ec4564ef334f42bfc8..f329548742751311bfa2582fb7844e2ae42b905d 100644
--- a/modules/search_api_db/search_api_db.info.yml
+++ b/modules/search_api_db/search_api_db.info.yml
@@ -2,6 +2,6 @@ type: module
 name: Database Search
 description: Offers an implementation of the Search API that uses database tables for indexing content.
 package: Search
-core_version_requirement: ^10.2 || ^11
+core_version_requirement: ^10.2 || ^11 || ^12
 dependencies:
   - search_api:search_api
```

Lines starting with `-` go, lines starting with `+` come, and the lines around them show where. Programs that apply patches use those lines to find the place, even if the file has changed a little elsewhere.

## Where fixes come from

On drupal.org, fixes come in three forms, and you can turn each into a patch file:

- **A merge request** (*MR*): a proposed change, waiting for the maintainers to accept it. The issue page links to it, as **!64** or similar. Add `.diff` to its address on git.drupalcode.org, and you have it as a patch: `https://git.drupalcode.org/project/search_api_autocomplete/-/merge_requests/64.diff`. Keep in mind that a merge request can still change: people improve it until it's accepted.
- **A commit**: a change the maintainers have accepted into the module's development code, but not yet released. Add `.patch` to the commit's address: `https://git.drupalcode.org/project/search_api/-/commit/ece4453f.patch`.
- **A patch file** attached to an issue: the older way, still common in older issues.

Download the file, and save it in a folder called `patches/` next to `composer.json`, with a name that says what it is: the module, the issue number, and a few words. `search_api-3552883-initial-preprocess.patch`, for example. Keeping the file in your project, rather than downloading it from drupal.org every time, means it can't change under you.

Sometimes you need only part of a merge request. Our Database Search fix was the description-file part of a bigger merge request, which also changed code we didn't need. A patch is a text file, and you can cut it down to the files you want; that's what we did.

## The composer-patches plugin

Composer can't apply patches on its own. The **composer-patches** plugin, by Cameron Eagans, teaches it, and nearly every Drupal project uses it. Add it once:

```
ddev composer require cweagans/composer-patches:^2
```

Composer asks whether to trust the plugin, because plugins run code during installs; answer `y`. Then list your patches in `composer.json`, under `extra`, with the module's Composer name, a description, and the file. This is the list we used, from the book's repository:

`composer.json` ([source](../examples/search/composer-extra.json))

```json
{
    "extra": {
        "patches": {
            "drupal/search_api_autocomplete": [
                {
                    "description": "Add Drupal 12 support https://git.drupalcode.org/project/search_api_autocomplete/-/work_items/3634845 (MR !64)",
                    "url": "patches/search_api_autocomplete-3634845-drupal-12.patch"
                }
            ],
            "drupal/search_api": [
                {
                    "description": "Drupal 12: theme hooks use 'initial preprocess' instead of template_preprocess_HOOK() (committed to 8.x-1.x as ece4453f, not in 1.43) https://www.drupal.org/project/search_api/issues/3552883",
                    "url": "patches/search_api-3552883-initial-preprocess.patch"
                },
                {
                    "description": "Drupal 12: ^12 for search_api_db and search_api_db_defaults, the .info.yml part of MR !371 https://www.drupal.org/project/search_api/issues/3630149",
                    "url": "patches/search_api-3630149-db-info.patch"
                }
            ]
        },
        "drupal-lenient": {
            "allowed-list": [
                "drupal/search_api_autocomplete"
            ]
        }
    }
}
```

The descriptions are for people: say what the patch fixes, and link the issue, so that you, or whoever looks after the site next year, can check whether it's still needed. (Ignore `drupal-lenient` for now; it's the next section.) The patch files themselves go in your `patches/` folder; ours are in [the book's `examples/search/patches/` folder](https://github.com/drupalviking/drupal-open-university-books/tree/main/site-building/examples/search/patches), if you want to see what they look like. If your `composer.json` already has an `extra` section, as Drupal's usually does, add `patches` inside it, next to what's there.

Then tell the plugin to read the list, and apply it:

```
ddev composer patches-relock
ddev composer patches-repatch
```

`patches-relock` writes `patches.lock.json`, a record of every patch and a checksum of its file, which you commit with `composer.json` and `composer.lock`. `patches-repatch` removes the patched modules and installs them again, with the patches applied. Composer lists each module as it patches it:

```
  - Patching drupal/search_api
  - Patching drupal/search_api_autocomplete
```

From now on, every `composer install` and `composer update` applies them, on every copy of the site.

## Modules without a release for your Drupal: the lenient plugin

Search API Autocomplete was a different case. Its newest release said, in its own Composer file, that it worked with Drupal 10 and 11. On our Drupal 12 site, Composer refused to install it, before any patch had a chance. (You'll meet the same today with other modules, such as Focal Point and Honeypot, which have no release for Drupal 12 while we write this.) The **composer-drupal-lenient** plugin, by Matt Glaman, lets Composer install it anyway, for the modules you name, and only those:

```
ddev composer require mglaman/composer-drupal-lenient
ddev composer config --merge --json extra.drupal-lenient.allowed-list '["drupal/search_api_autocomplete"]'
```

The second command adds the module to the plugin's list, `drupal-lenient` in the `composer.json` above. After that, `ddev composer require drupal/search_api_autocomplete` worked, and the patch from its merge request made it actually run on Drupal 12.

Be careful with this. The plugin only stops Composer from checking; it doesn't make the module work. A module whose release doesn't list your Drupal version may work fine (often the maintainers haven't updated the list yet), or it may break the site. Try it on a copy of the site first, as we did, and look at the module's issue queue for "Drupal 12" before you do: the work is usually there.

## When the release comes

A patch is meant to be temporary. For ours, it took less than four weeks: Search API 1.44 has both of its fixes, and Search API Autocomplete 1.13 supports Drupal 12. When a module has a release with the fix, update the module, and Composer will fail to apply the patch, because the change is already there:

```
No available patcher was able to apply patch patches/search_api-3630149-db-info.patch to drupal/search_api
```

Composer stops there, and the module may be left half installed, so don't leave it like that. That's your sign. Remove the patch from `composer.json`, delete its file from `patches/`, run `ddev composer patches-relock`, and commit. For a lenient module, remove it from the `allowed-list` too, once it has a release for your Drupal.

Check your patches now and then anyway: the issue's status (*Where Next?*) tells you whether the fix was accepted, changed, or turned down.

## Giving back

If you made a patch yourself, because nobody had posted a fix, post it. Open an issue, or comment on the one that's there, describe the problem and how to see it, and offer your fix as a merge request from the issue's fork. (drupal.org used to take patch files attached to issues; its documentation now calls that deprecated, and asks for merge requests.) *Where Next?* walks through it. The next person with the same problem will find it, and the maintainers can include it in the next release, and then you can remove the patch from your own site. That's how open source works: a fix shared once saves everyone else the trouble.

## Want to know more?

- [composer-patches](https://docs.cweagans.net/composer-patches/) documentation, and Drupal's own page on [patching with Composer](https://www.drupal.org/docs/develop/using-composer/manage-dependencies#patches).
- [composer-drupal-lenient](https://github.com/mglaman/composer-drupal-lenient).
- [Making a patch](https://www.drupal.org/docs/develop/git/using-git-to-contribute-to-drupal/making-a-drupal-patch-with-git) and [merge requests on drupal.org](https://www.drupal.org/docs/develop/git/using-gitlab-to-contribute-to-drupal/creating-merge-requests).
