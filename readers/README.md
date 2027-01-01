# Drupal Open University books

Free, open books about Drupal, for students, teachers and self-learners, with everything you need to follow along. Made for the Drupal Open University Initiative.

## The books

| Book | For whom | Download |
|---|---|---|
| **Building Websites with Drupal**: a beginner's guide to Drupal core and Drupal CMS | You've never seen Drupal before. No programming needed. | [PDF](https://github.com/drupalviking/drupal-open-university-books/releases/latest/download/building-websites-with-drupal.pdf) |
| **Theming Drupal**: building themes with Single Directory Components | You know Drupal as a site builder, or you're a front-end developer new to Drupal. HTML and CSS needed. | [PDF](https://github.com/drupalviking/drupal-open-university-books/releases/latest/download/theming-drupal.pdf) |

More books are on their way. Every version is on the [Releases](https://github.com/drupalviking/drupal-open-university-books/releases) page.

## Get the files

Select **Code** > **Download ZIP** at the top of this page, and unpack it. You don't need to know Git. (If you do: `git clone https://github.com/drupalviking/drupal-open-university-books.git`.)

| Folder | What's in it |
|---|---|
| `site-building/examples/` | The files *Building Websites with Drupal* uses: the club's photos and logo, the Spanish texts, patches, and more. When the book says `examples/`, it means this folder. |
| `sites/` | The finished websites from the book, on Drupal core and on Drupal CMS, in pieces the scripts put together. |
| `scripts/` | The scripts that build and reset those websites on your computer. |

*Theming Drupal*'s themes, a complete copy after every step of every chapter, and the scripts that build its two websites, are in its own repository, [theming-drupal](https://github.com/drupalviking/theming-drupal): the book's Chapter 1 and Appendix C show how to use them.

## Build the finished websites

*Building Websites with Drupal* builds a website for **Lens & Trail**, a small photography and hiking club in Edinburgh. You can have the finished one on your own computer, to compare with yours or just to look around.

You need [DDEV](https://ddev.com) (the book's Chapter 4 shows how to install it), an internet connection, and a few gigabytes of disk space. On Windows, run the commands in WSL2, where DDEV runs.

Open a terminal in the folder you unpacked, and run one of these:

```bash
bash scripts/setup.sh core    # the Drupal core website
bash scripts/setup.sh cms     # the Drupal CMS website
bash scripts/setup.sh         # both
```

It downloads Drupal and its modules, so it takes a while. At the end it shows the website's address. Log in with the username `admin` and the password `12345`.

| Website | Folder | DDEV name |
|---|---|---|
| Drupal core | `built-sites/lens-and-trail-finished` | `lens-and-trail-finished` |
| Drupal CMS | `built-sites/lens-and-trail-cms-finished` | `lens-and-trail-cms-finished` |

They have names of their own, so they never touch the website you build yourself while you read.

The upcoming hikes on these websites are in December 2037 and January 2038, so they stay upcoming for years; the book's figures say 2026. Chapter 7 of *Building Websites with Drupal* explains why ("About the dates in this book").

> **Warning:** These websites are for your own computer only. Never put one on the internet: everyone can read its password here.

### Start over

Tried something and broke it? This puts a website's content and settings back as they were when you built it:

```bash
bash scripts/reset.sh core    # or cms
```

If you changed the website's code too, for example by adding modules with Composer, build it again from scratch:

```bash
bash scripts/reset.sh core --rebuild
```

### What's different from the book

- The AI features are there, but switched off: they need your own API keys, as the book explains.
- On the Drupal CMS website, the header and footer are in English on the Spanish pages too.
- The Drupal core website's Status report says it was installed with the Minimal profile.

## Found a mistake?

The books are written in repositories of their own, and that's where we fix things. Please open an issue, or send a pull request, there:

- *Building Websites with Drupal*: [developing-open-sourced-web-software-with-drupal](https://github.com/drupalviking/developing-open-sourced-web-software-with-drupal)
- *Theming Drupal*: [theming-drupal](https://github.com/drupalviking/theming-drupal)

This repository is put together by a script from those, so changes made here would be lost.

## License

The books, their images and their example files are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/): share and adapt them, also commercially, as long as you credit the book and share your changes under the same license. Some files have other licenses: see [LICENSES.md](LICENSES.md).
