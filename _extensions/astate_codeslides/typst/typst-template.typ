// A-State CS Typst Presentation Template

// Official A-State brand colors
// Source: https://www.astate.edu/a/marketing/pcs/graphic-standards/
#let astate-scarlet = rgb("#CC092F")  // Pantone 186 C - Official A-State Scarlet
#let astate-red = astate-scarlet      // Alias for compatibility
#let astate-black = rgb("#000000")    // Pantone Black 6 C - Official A-State Black
#let astate-white = rgb("#FFFFFF")    // Official A-State White
#let astate-gray = rgb("#6B6E6C")     // Preferred A-State grey

// A-State scarlet variations for design emphasis
#let astate-wine = rgb("#990022")     // Darker shade of scarlet for emphasis
#let astate-lightred = rgb("#E64068") // Lighter shade of scarlet for bullet markers

// Custom slide colors (not A-State branded)
#let slide-blue = rgb("#1A5490")      // Darker blue for diagrams/emphasis
#let astate-muted = rgb("#5A5A5A")    // Blockquotes, captions, asides
#let astate-margin-x = 1.2em          // Horizontal page margin for 3:2 slide parity

// `.inverse` dark slide.  The background is the theme's `.inverse` value; the
// text colours are what Reveal actually renders, since its dark-background
// handling overrides `.inverse`'s own grey text with white.
#let astate-inverse-bg = rgb("#272822")
#let astate-inverse-fg = astate-white
#let astate-inverse-code = rgb("#FFA07A")

// Custom bullet markers: three squares in an L, one per nesting level.
//
// The box must be given an explicit width and height.  Without them it is
// zero-sized, `place` resolves against nothing, and the squares drift below
// and left of their own line -- which is what they used to do.  `baseline`
// then lifts the marker to sit with the text rather than hang under it.
#let astate-bullet(size, color) = box(
  width: size * 2,
  height: size * 2,
  baseline: size,
  {
    place(top + left, square(size: size, fill: color))
    place(top + left, dx: size, square(size: size, fill: color))
    place(top + left, dy: size, square(size: size, fill: color))
  },
)

#let astate-bullet-1 = astate-bullet(4pt, astate-wine)
#let astate-bullet-2 = astate-bullet(3pt, astate-red)
#let astate-bullet-3 = astate-bullet(2.5pt, astate-lightred)

// Counter used by the show footnote.entry rule to detect the first entry on
// each page.  Reset to 0 in the page header so the count restarts per slide.
#let slide-note-fn-counter = counter("slide-note-fn-on-page")

// slide-note: places an unnumbered note at the bottom of the slide, styled to
// match footnote entries, appearing above any numbered footnotes on the page.
//
// Rendering strategy:
//   - The body is emitted as a metadata element so it can be queried by page
//     regardless of source order relative to any footnote calls.
//   - When numbered footnotes coexist, the show footnote.entry rule (below)
//     prepends the slide-note above the first entry with a single separator.
//   - When no numbered footnotes exist, place(bottom + left) renders it.
#let slide-note(body) = {
  [#metadata(body)<slide-note>]

  context {
    let loc = here()
    let fn-count = query(footnote.entry).filter(e => e.location().page() == loc.page()).len()
    if fn-count == 0 {
      let notes = query(<slide-note>).filter(e => e.location().page() == loc.page())
      if notes.len() > 0 {
        place(
          bottom + left,
          block(
            width: 100%,
            {
              line(length: 30%, stroke: 0.5pt + luma(150))
              pad(left: 0.585em, text(size: 0.65em, notes.last().value))
            }
          )
        )
      }
    }
  }
}

// Current slide title, used to paint the scarlet bar.  A level-2 heading sets
// it; a level-1 section divider clears it.  `---` (horizontalrule) starts a new
// slide without a heading, so it re-paints the bar from this state rather than
// losing it -- matching Reveal, where an untitled `---` slide keeps the banner.
//
// Reading the state works because every update happens earlier in the flow than
// the read: the heading updates it, then the next `---` reads it.  Painting from
// the page header instead would read at the top of the page, i.e. before the
// heading that sets the title, and show the previous slide's title.
#let slide-title = state("astate-slide-title", none)

// The scarlet title bar: title on the left, `N / M` on the right.  Drawn with
// `place` so it does not occupy flow space, and over-wide with negative offsets
// so it bleeds to all three edges.
//
// `body` may be none, giving a bare bar with just the counter.  Section
// dividers use that: in Reveal the banner is the page's top border and is
// always present, so a divider there shows an empty bar rather than no bar.
#let slide-bar(body, black-strip: false) = {
  // Reset to body base (20.5pt) so `em` offsets and bar metrics are
  // identical across `#` dividers, `##` slides, and `---` continuations.
  set text(size: 20.5pt, fill: white, weight: "bold")
  place(
    top + left,
    dx: -astate-margin-x,
    dy: -2.0em,
    block(
      width: 100% + 2 * astate-margin-x,
      height: 20pt,
      fill: astate-red,
      inset: (x: astate-margin-x),
      {
        show math.equation: set text(fill: white, size: 1em)
        grid(
          columns: (1fr, auto),
          rows: 100%,
          align: (left + horizon, right + horizon),
          text(size: 13.3pt, if body != none { body } else { [] }),
          context text(
            size: 9.5pt,
            weight: "regular",
            str(counter(page).get().first())
              + " / "
              + str(counter(page).final().first())
          ),
        )
      }
    )
  )
  if black-strip {
    place(
      top + left,
      dx: -astate-margin-x,
      dy: -2.0em,
      rect(width: 100% + 2 * astate-margin-x, height: 4.7pt, fill: astate-black, stroke: none),
    )
  }
  v(0.2em)
}

// A new slide with no heading of its own (`---`), inheriting the current title.
#let continuation-slide() = {
  pagebreak(weak: true)
  context slide-bar(slide-title.get())
}

// True while a code block is being laid out.  Code blocks are built from
// inline `raw` tokens, so a rule meant for inline code has to skip them.
#let astate-in-code-block = state("astate-in-code-block", false)

// `.inverse` dark slide.  A div cannot repaint the page, so the shared filter
// wraps the slide's body in this function, which leaves a marker; the page
// background looks for a marker on its own page.  Querying by page, rather
// than reading a state, is order-independent: the background is drawn before
// the body that sets anything.
#let astate-inverse-slide(body) = {
  [#metadata(none)<astate-inverse>]
  set text(fill: astate-inverse-fg)
  // Subheading rules set black explicitly, so a plain text fill misses them.
  show heading: set text(fill: astate-inverse-fg)
  // Inline code: the token functions hard-code a dark fill.
  show raw.where(block: false): it => context {
    if astate-in-code-block.get() { it } else { text(fill: astate-inverse-code, it) }
  }
  body
}

#let astate-on-inverse-page() = {
  let page = here().page()
  query(<astate-inverse>).any(m => m.location().page() == page)
}

#let astate-inverse-background = context {
  if astate-on-inverse-page() {
    rect(width: 100%, height: 100%, fill: astate-inverse-bg)
  }
}

#let astate-keyterm(light, dark, body) = context {
  let col = if astate-on-inverse-page() { dark } else { light }
  text(fill: col, weight: "bold", style: "italic", body)
}

// Code-block line highlighting.
//
// Quarto's typst writer drops `code-line-numbers`: it emits Skylighting(...)
// with no notion of a highlighted line, so a line-focus deck loses its focus
// entirely in the PDF.  Skylighting is defined in the preamble, above this
// partial, so it can be shadowed here.  The shared filter wraps such a code
// block in `astate-code-highlight`, which parks the line list in a state that
// the shadowed Skylighting reads back.
#let astate-hl-lines = state("astate-hl-lines", ())

#let astate-code-highlight(lines, body) = {
  astate-hl-lines.update(lines)
  body
  astate-hl-lines.update(())
}

#let astate-hl-fill = rgb("#DCE9FB")

#let Skylighting(fill: none, number: false, start: 1, sourcelines) = context {
  let highlighted = astate-hl-lines.get()
  let blocks = []
  let lnum = start - 1
  let bgcolor = rgb("#f1f3f5")
  let gutter = if start + sourcelines.len() > 999 { 30pt } else { 24pt }
  for ln in sourcelines {
    lnum = lnum + 1
    let line = []
    if number {
      line = line + box(width: gutter, text(fill: rgb("#aaaaaa"), [ #lnum ]))
    }
    line = line + ln
    if highlighted.contains(lnum) {
      // A box, not a block: the source lines are inline content separated by
      // EndLine(), so a block would break the paragraph and either open gaps
      // around the highlighted line or, with its spacing zeroed, collapse the
      // leading around it.  A box keeps the line in normal line layout.
      blocks = blocks + box(
        width: 100%,
        fill: astate-hl-fill,
        outset: (x: 4pt, y: 1.5pt),
        line,
      ) + EndLine()
    } else {
      blocks = blocks + line + EndLine()
    }
  }
  astate-in-code-block.update(true)
  block(fill: bgcolor, width: 100%, inset: 8pt, radius: 2pt, blocks)
  astate-in-code-block.update(false)
}

// Callout box function (matches Quarto's built-in Typst callout signature)
// Styled for A-State CS presentations
#let callout(
  body: [],
  title: "Callout",
  background_color: rgb("#dae6fb"),
  icon: none,
  icon_color: rgb("#0758E5"),
  body_background_color: white
) = {
  block(
    breakable: false,
    width: 100%,
    fill: background_color,
    stroke: (left: 3pt + icon_color),
    inset: 0pt,
    radius: 3pt,
    {
      // Header
      block(
        width: 100%,
        inset: (x: 0.8em, y: 0.5em),
        [
          #text(fill: icon_color, weight: "bold")[
            #if icon != none [#icon ]
            #title
          ]
        ]
      )
      // Body
      if body != [] {
        block(
          width: 100%,
          fill: body_background_color,
          inset: (x: 0.8em, y: 0.6em),
          body
        )
      }
    }
  )
}

#let template(
  title: none,
  subtitle: none,
  authors: (),
  institute: none,
  textbook: none,
  date: none,
  course: none,
  decktitle: none,
  body,
) = {
  // Base page setup (3:2 aspect matching RevealJS 1050 x 700)
  set page(
    width: 250.5mm,
    height: 167mm,
    fill: astate-white,
    background: astate-inverse-background,
    margin: (top: 2.0em, bottom: 3em, x: astate-margin-x),
    numbering: none,  // Disable default page numbering
    header: context { slide-note-fn-counter.update(0) },
  )

  // Body size is set so text occupies the same fraction of the slide as it does
  // in Reveal: 23pt in Reveal's 700px-tall coordinate space is 4.4% of slide
  // height, and 17.5pt on a 167mm page was only 3.7% -- the PDF read noticeably
  // smaller than the deck being authored.
  //
  // Source Sans Pro is bundled with the extension (via `font-paths: [fonts]`)
  // to match Reveal's theme typeface with zero system-font warnings.
  set text(
    font: "Source Sans Pro",
    size: 20.5pt,
    fill: astate-black,
  )

  // Math styling: use Typst's embedded New Computer Modern Math, scaled
  // relative to the surrounding text (so it matches body size and scales with
  // `.small`/`.large`), and inherit text colour (e.g. white on `.inverse`).
  show math.equation: set text(
    font: "New Computer Modern Math",
    size: 1em,
  )

  // Figure caption styling - reduce size relative to body text
  show figure.caption: set text(size: 0.75em)

  // Footnote styling.
  // The built-in separator is disabled; instead, the show rule below renders a
  // separator line before the first entry on each page.  When a slide-note
  // exists on the same page, it is rendered between the separator line and the
  // first numbered entry, producing a single visual divider for both kinds.
  set footnote.entry(separator: none)
  show footnote.entry: it => {
    context {
      let c = slide-note-fn-counter.get().first()
      if c == 0 {
        // First footnote entry on this page — prepend separator (and slide-note
        // if present).
        let loc = here()
        let notes = query(<slide-note>).filter(e => e.location().page() == loc.page())
        if notes.len() > 0 {
          block(width: 100%, above: 0.3em, below: 0.2em, {
            line(length: 30%, stroke: 0.5pt + luma(150))
            pad(left: 0.585em, text(size: 0.65em, notes.last().value))
          })
        } else {
          block(above: 0.3em, line(length: 30%, stroke: 0.5pt + luma(150)))
        }
      }
      slide-note-fn-counter.step()
    }
    set text(size: 0.65em)
    it
  }

  // Paragraph settings.  Ragged right, matching Reveal, which does not justify:
  // justified text on a slide opens rivers in the short measure.
  set par(
    leading: 0.65em,
    justify: false,
  )

  // List styling with custom bullets
  // Levels 4+ will use the same marker as level 3
  set list(
    marker: (astate-bullet-1, astate-bullet-2, astate-bullet-3, astate-bullet-3, astate-bullet-3),
    indent: 1em,
    body-indent: 0.75em,
  )

  set enum(
    numbering: "1.",
    indent: 1em,
  )

  // Regular emphasis (italic) - just make it italic, no color
  show emph: it => text(style: "italic")[#it.body]

  // Regular bold - just make it bold, no color change
  // Key terms (**_text_**) are handled by the keyterms.lua filter
  show strong: it => text(weight: "bold")[#it.body]

  // Quote blocks: grey left rule and muted text, matching the Reveal theme.
  // These used to be italic, which Reveal's are not.
  show quote.where(block: true): it => {
    set text(fill: astate-muted)
    block(
      width: 100%,
      inset: (left: 0.8em, right: 0.8em, y: 0.4em),
      stroke: (left: 3pt + astate-muted),
      {
        pad(left: 0.5em, right: 1em, it.body)
      }
    )
  }

  // Level 3 and deeper headings are in-slide subheadings, rendered in the body.
  show heading.where(level: 3): set text(size: 1.1em, fill: astate-black)
  show heading.where(level: 4): set text(size: 1.0em, fill: astate-black)

  // Level 2 headings start a new slide; the title goes in the scarlet bar and
  // is not repeated in the body.
  show heading.where(level: 2): it => {
    pagebreak(weak: true)
    slide-title.update(it.body)
    slide-bar(it.body)
  }

  // Level 1 headings are full-bleed section-divider slides: large centered
  // scarlet title, no bar.  The footer stays, so numbering runs continuously and
  // the slide count matches Reveal, which treats a section as a slide too.
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    slide-title.update(none)
    slide-bar(none, black-strip: true)
    v(1fr)
    align(center, text(size: 2.2em, weight: "bold", fill: astate-red, it.body))
    v(1fr)
  }

  // Title slide
  if title != none {
    // Title slide with no header/footer
    set page(
      header: none,
      footer: none,
      margin: 0pt,
    )

    // Top bars - black and red
    place(top, {
      block(width: 100%, height: 4.7pt, fill: astate-black, spacing: 0pt, above: 0pt, below: 0pt)
      v(-0.1pt)
      block(width: 100%, height: 15.3pt, fill: astate-red, spacing: 0pt, above: 0pt, below: 0pt)
    })

    // Title block, mirroring partials/title-slide.html: title, subtitle,
    // textbook, authors, institute.
    v(3cm)
    align(center, {
      text(size: 2.5em, weight: "bold", fill: astate-red, title)
      if subtitle != none {
        v(0.4em)
        text(size: 1.2em, fill: astate-black, subtitle)
      }
      if textbook != none {
        v(0.6em)
        // The book marker needs an emoji-capable font installed; without one
        // Typst drops the glyph and the textbook line still reads fine.
        // Naming fallback fonts explicitly would warn on every render for
        // users who do not have them.
        text(size: 0.75em, fill: astate-muted, [📚 #textbook])
      }
      if authors.len() > 0 {
        v(0.9em)
        for a in authors {
          text(size: 0.9em, fill: astate-black, a.name)
          linebreak()
        }
      }
      if institute != none {
        text(size: 0.75em, fill: astate-muted, institute)
        linebreak()
      }
      if date != none {
        v(0.5em)
        text(size: 0.8em, fill: astate-black, date)
      }
    })

    v(1fr)

    // Footer, matching the content slides and Reveal's title slide.
    place(bottom + left, pad(left: astate-margin-x, bottom: 0.8em, text(size: 9pt, fill: astate-gray, {
      if course != none {
        course
        h(0.25em)
        sym.bullet
        h(0.25em)
      }
      if decktitle != none { decktitle } else if title != none { title }
    })))

    pagebreak()

    // Content slides with headers and footers
    set page(
      width: 250.5mm,
      height: 167mm,
      fill: astate-white,
      background: astate-inverse-background,
      margin: (top: 2.0em, bottom: 3em, x: astate-margin-x),
      numbering: none,
      header: context { slide-note-fn-counter.update(0) },
    )
  }

  // Custom footer on every page (except title)
  set page(footer: context {
    let page-num = counter(page).get().first()
    let total-pages = counter(page).final().first()

    // Only show footer on content slides (page > 1)
    if page-num > 1 {
      let progress = (page-num - 2) / calc.max(1, total-pages - 2)

      // Container for footer elements
      block(width: 100%, height: 2em, {
        // Left-aligned title
        place(
          left + top,
          dy: 0.35em,
          text(size: 9pt, fill: astate-gray, {
            if course != none {
              course
              h(0.25em)
              sym.bullet
              h(0.25em)
            }
            if decktitle != none {
              decktitle
            } else if title != none {
              title
            }
          })
        )

        // Progress bar at the very bottom
        place(
          left + bottom,
          dx: -astate-margin-x,
          dy: -1em,
          {
            // Gray background bar
            rect(width: 100% + 2 * astate-margin-x, height: 4pt, fill: astate-gray, stroke: none)
            // Red progress overlay
            place(left + top, rect(width: (100% + 2 * astate-margin-x) * progress, height: 4pt, fill: astate-red, stroke: none))
          }
        )
      })
    }
  })

  body
}
