// The covers of the Drupal Open University books: one layout, one color each.
//
// Each book's cover.typ and back.typ import this file and call front() or
// back() with the book's number. The same file goes in every book's
// repository, so keep the copies the same (this one is the master, in
// Theming Drupal).
//
// The fonts are Bricolage Grotesque (SIL Open Font License, fonts/OFL.txt).
// Build from the repository's root, for example:
//   typst compile --root . --font-path cover/fonts cover/cover.typ cover/cover.pdf
//
// The colors: cream text on each book's color is at least 6.8:1. The sand
// label is 3.5:1 on the green and terracotta, so it's set at 14pt bold, WCAG's
// large text (3:1).

#let cream = rgb("#f6f1e6")
#let sand = rgb("#d9a45b")
#let author = "Hilmar Kári Hallbjörnsson"
#let readers = "github.com/drupalviking/drupal-open-university-books"

#let books = (
  (
    number: 1,
    color: rgb("#1f5c3d"), // deep green
    title: [Building \ Websites \ with Drupal],
    plain: "Building Websites with Drupal",
    subtitle: [A beginner’s guide to Drupal core and Drupal CMS],
    photo: "photos/glencorse-reservoir-portrait.jpg",
    alt: "Glencorse Reservoir from the hillside",
    credit: [Jaroslaw Musialkowski, CC BY-SA 4.0, via Wikimedia Commons (cropped)],
    blurb: [Learn Drupal by building a real website: the site of Lens & Trail, a small photography and hiking club in Edinburgh. Not a toy site, but the kind an organization runs, with different kinds of content, people who log in and edit, lists that update themselves, photos in every size and two languages. You don't need to know how to program, only to be comfortable typing a few commands.],
    points: (
      [Install Drupal and Drupal CMS on your own computer],
      [Content types, fields, media and taxonomy],
      [Lists with Views, pages with Layout Builder and Canvas],
      [Users, roles, translations, search and AI],
      [Keeping a site safe, and taking it live],
    ),
    readers: [For students, Drupal in a Day participants and anyone curious about Drupal.],
  ),
  (
    number: 2,
    color: rgb("#8a3a22"), // deep terracotta
    title: [Theming \ Drupal],
    plain: "Theming Drupal",
    subtitle: [Themes for Drupal core and Drupal CMS, from Starterkit to Mercury],
    photo: "photos/carnethy-hill-views.jpg",
    alt: "The view from Carnethy Hill",
    credit: [Alan O’Dowd, CC BY-SA 2.0, via Wikimedia Commons (cropped)],
    blurb: [Give the Lens & Trail club a look of its own. Starting from the two sites built in the first book, you design the club's theme in Penpot, then build it twice: from Drupal core's Starterkit, in plain modern CSS with no build step, and from Mercury on Drupal CMS, with Tailwind. Every step is a working theme, tested on a real site.],
    points: (
      [Design tokens, from Penpot to CSS and Tailwind],
      [Twig, preprocess functions and Single Directory Components],
      [Images, menus, heroes, forms and Views],
      [Components for editors in Canvas and Layout Builder],
      [Accessibility, performance, translations and keeping a theme up to date],
    ),
    readers: [For site builders who know Drupal, and front-end developers who are new to it.],
  ),
  (
    number: 3,
    color: rgb("#1d3f6e"), // deep blue
    title: [Extending \ Drupal],
    plain: "Extending Drupal",
    subtitle: [Writing your own modules for Drupal 11 and 12],
    photo: "photos/turnhouse-hill-glencorse.jpg",
    alt: "Turnhouse Hill across Glencorse Reservoir",
    credit: [dave souza, CC BY-SA 4.0, via Wikimedia Commons (cropped)],
    blurb: [When site building isn't enough, you write a module. This book starts with the first info file and goes all the way to your own entity types, plugin types and field types, the way modern Drupal does it: object-oriented hooks, services with autowiring, attributes and configuration. Every listing is a complete, tested module.],
    points: (
      [Routes, controllers, forms, blocks and events],
      [Configuration, entities, your own entity and plugin types],
      [Access control, caching, JavaScript and translation],
      [Batches, queues, files, Views and migrations],
      [Automated tests, security, web services and sharing your module],
    ),
    readers: [For PHP developers who know Drupal as site builders and want to go further.],
  ),
  (
    number: 4,
    color: rgb("#5b2a52"), // deep plum
    title: [Building \ Online Stores \ with Drupal],
    plain: "Building Online Stores with Drupal",
    // A draft: Book 4 isn't written yet. The author decides the subtitle and the text.
    subtitle: [Selling online with Drupal],
    photo: "photos/pentland-hills-winter.jpg",
    alt: "A burn in the Pentland Hills in winter",
    credit: [Bops92, CC BY-SA 4.0, via Wikimedia Commons (cropped)],
    blurb: [Turn a Drupal site into a shop. This book builds an online store step by step: products and their variations, a cart and a checkout, payments, taxes and shipping, and the emails and pages a customer sees along the way.],
    points: (
      [Products, variations and prices],
      [The cart and the checkout],
      [Payments, taxes and shipping],
      [Orders, customers and their emails],
    ),
    readers: [For site builders and developers who know Drupal.],
  ),
)

#let page-setup(book, body) = {
  set document(title: book.plain, author: author)
  set page(paper: "a4", margin: 0pt, fill: book.color)
  set text(font: "Bricolage Grotesque", lang: "en", hyphenate: false, fill: cream)
  set par(leading: 0.42em)
  body
}

// The front: the lens (a sand ring with the photo in it) and the title.
#let front(n) = {
  let book = books.at(n - 1)
  let radius = 9cm
  show: page-setup.with(book)
  place(top + left, dx: 4.4cm, dy: -3.6cm, circle(radius: radius + 0.55cm, stroke: 5pt + sand))
  place(top + left, dx: 4.95cm, dy: -3.05cm, box(width: 2 * radius, height: 2 * radius, radius: radius, clip: true,
    image(book.photo, width: 2 * radius, height: 2 * radius, fit: "cover", alt: book.alt)))
  place(dx: 2.2cm, dy: 16.2cm, block(width: 17cm, {
    text(14pt, fill: sand, weight: "bold")[Book #book.number]
    v(0.5cm)
    text(50pt, weight: "bold", book.title)
    v(0.3cm)
    block(width: 15cm, text(15pt, book.subtitle))
  }))
  place(bottom, dx: 2.2cm, dy: -1.9cm, text(15pt, author))
  // The photo's license requires the credit.
  place(bottom, dx: 2.2cm, dy: -0.8cm, text(7pt)[Photo: #book.credit])
}

// The series: four small lenses, this book's with a sand ring.
#let series(n) = {
  text(14pt, fill: sand, weight: "bold")[Drupal Open University]
  v(0.35cm)
  grid(columns: (1.1cm, 1fr), column-gutter: 0.4cm, row-gutter: 0.3cm,
    ..books.map(b => (
      align(horizon, circle(radius: 0.42cm, fill: b.color,
        stroke: if b.number == n { 3pt + sand } else { 1pt + cream })),
      align(horizon, text(11.5pt, weight: if b.number == n { "bold" } else { "regular" },
        [Book #b.number: #b.plain])),
    )).flatten())
}

// The back: what the book is, what's in it, who it's for, the series.
#let back(n) = {
  let book = books.at(n - 1)
  show: page-setup.with(book)
  // A quarter of the front's ring, coming in from the top right corner.
  place(top + right, dx: 6cm, dy: -6cm, circle(radius: 6cm, stroke: 5pt + sand))
  place(dx: 2.2cm, dy: 3cm, block(width: 13.5cm, {
    set par(leading: 0.62em)
    text(14pt, fill: sand, weight: "bold")[Book #book.number]
    v(0.2cm)
    text(30pt, weight: "bold", book.plain)
    v(0.7cm)
    text(13pt, book.blurb)
    v(0.7cm)
    text(14pt, fill: sand, weight: "bold")[In this book]
    v(0.2cm)
    set list(marker: text(fill: sand)[•], body-indent: 0.5em, spacing: 0.55em)
    text(12pt, list(..book.points))
    v(0.5cm)
    text(12pt, book.readers)
  }))
  place(dx: 2.2cm, dy: 20.2cm, block(width: 14.5cm, series(n)))
  place(bottom, dx: 2.2cm, dy: -1.6cm, block(width: 16.6cm, {
    set par(leading: 0.55em)
    text(10pt)[Free to read, share and adapt, under the Creative Commons Attribution-ShareAlike 4.0 license. The books, their code and the finished sites: #strong(readers)]
  }))
  place(bottom, dx: 2.2cm, dy: -0.8cm, text(7pt)[Cover photo: #book.credit])
}
