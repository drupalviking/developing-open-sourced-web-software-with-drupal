// The look of the PDF. tools/pdf.py puts this before the chapters.
#let green = rgb("#1f5c3d")
#let rule = luma(190)
// The images, next to the main file or one folder up (a chapter on its own).
#let images = sys.inputs.at("images", default: "images")
#let draft = sys.inputs.at("draft", default: "") != ""
#let sizes = json("sizes.json")

#set page(paper: "a4", margin: (x: 2.5cm, top: 2.6cm, bottom: 2.4cm), numbering: "1", header: context {
  let page = here().page()
  let chapters = query(heading.where(level: 1))
  let before = chapters.filter(h => h.location().page() < page)
  if before.len() > 0 and not chapters.any(h => h.location().page() == page) {
    set text(9pt, fill: luma(90))
    before.last().body
    v(-4pt)
    line(length: 100%, stroke: 0.4pt + rule)
  }
})
#set text(font: "Libertinus Serif", size: 11pt, lang: "en", region: "us")
#set par(leading: 0.68em, spacing: 1.05em)
#show heading: set text(font: "Bricolage Grotesque", hyphenate: false)
#show heading.where(level: 1): it => { pagebreak(weak: true); block(below: 1.4em, text(23pt, fill: green, it.body)) }
#show heading.where(level: 2): it => block(above: 1.7em, below: 0.8em, sticky: true, text(15pt, fill: green, it.body))
#show heading.where(level: 3): it => block(above: 1.4em, below: 0.7em, sticky: true, text(12pt, it.body))
#show link: set text(fill: rgb("#0b5a8a"))
#show raw: set text(font: "DejaVu Sans Mono", size: 8.6pt)
#show raw.where(block: true): it => block(fill: luma(245), inset: 9pt, radius: 3pt, width: 100%, it)

#set table(stroke: 0.4pt + rule, inset: 6pt, fill: (_, y) => if y == 0 { luma(243) })
#show table: set text(9.5pt)
#show table: set align(left)
#show table.cell.where(y: 0): set text(weight: "bold")
#show figure: set align(left)
#show figure: set block(breakable: true)
#let horizontalrule = line(length: 100%, stroke: 0.5pt + rule)

// A screenshot. tools/pdf.py works out its size (sizes.json). While it does,
// a draft has empty boxes, which is much faster.
#let shot(id, file, alt, caption) = {
  let size = sizes.at(id)
  let (w, h) = (size.at(0) * 1pt, size.at(1) * 1pt)
  block(breakable: false, above: 1.3em, below: 1.5em, width: 100%, align(center, {
    if draft { box(width: w, height: h) } else {
      box(stroke: 0.5pt + rule, image(images + "/" + size.at(2), width: w, height: h, alt: alt))
    }
    v(0.1em)
    text(9.5pt, style: "italic", fill: luma(70), caption)
  }))
}

// A small image inside a line of text.
#let shot-inline(id, file, alt) = {
  let size = sizes.at(id)
  box(baseline: 30%, image(images + "/" + size.at(2), width: size.at(0) * 1pt, alt: alt))
}

#let tints = (
  "Note": "#777777", "Try it": "#2e7d4f", "Drupalism": "#0b5a8a", "Warning": "#b3261e",
  "Under the hood": "#6b5b95", "Coming from WordPress": "#8a6d1b", "On Drupal CMS": "#0b7a75",
)
#let note-box(kind, body) = {
  let tint = rgb(tints.at(kind))
  block(width: 100%, fill: tint.lighten(92%), stroke: (left: 2.5pt + tint), inset: (x: 11pt, y: 9pt), body)
}
