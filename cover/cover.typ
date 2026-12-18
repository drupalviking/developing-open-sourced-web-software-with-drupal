// The temporary cover. Build it from the repository's root:
//   typst compile --root . --font-path cover/fonts cover/cover.typ cover/cover.pdf
// The fonts are Bricolage Grotesque (SIL Open Font License, fonts/OFL.txt), cut
// from the variable font at two weights.
#let green = rgb("#1f5c3d")
#let deep = rgb("#123a27")
#let cream = rgb("#f6f1e6")
#let radius = 8.1cm

#set document(title: "Building Websites with Drupal", author: "Hilmar Kári Hallbjörnsson")
#set page(paper: "a4", margin: 0pt, fill: cream)
#set text(font: "Bricolage Grotesque", lang: "en", hyphenate: false, fill: deep)
#set par(leading: 0.42em)

// The lens: a ring, and the photo in a circle inside it.
#place(top + left, dx: 4.95cm, dy: 11.65cm, circle(radius: radius + 0.55cm, stroke: 5pt + green))
#place(top + left, dx: 5.5cm, dy: 12.2cm, box(width: 2 * radius, height: 2 * radius, radius: radius, clip: true,
  image("/examples/photos/glencorse-reservoir-portrait.jpg", width: 2 * radius, height: 2 * radius, fit: "cover", alt: "Glencorse Reservoir from the hillside")))

#place(dx: 2.2cm, dy: 2.2cm, text(12pt, fill: green, weight: "bold")[Book 1])
#place(dx: 2.2cm, dy: 3.5cm, text(50pt, weight: "bold")[Building \ Websites \ with Drupal])
#place(dx: 2.2cm, dy: 9.7cm, text(15pt)[A beginner’s guide to Drupal core and Drupal CMS])
#place(bottom, dx: 2.2cm, dy: -1.9cm, text(15pt)[Hilmar Kári \ Hallbjörnsson])
// The photo's license requires the credit.
#place(bottom, dx: 2.2cm, dy: -0.7cm, text(7pt)[Photo: Jaroslaw Musialkowski, CC BY-SA 4.0, \ via Wikimedia Commons (cropped)])
