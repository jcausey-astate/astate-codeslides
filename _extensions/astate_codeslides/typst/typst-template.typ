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
// Slide geometry, mapped from what Reveal actually shows on screen.
//
// Reveal lays the slide out at 1050 x 700 and then scales it into the window
// with Quarto's default `margin: 0.1`, i.e. to 90%, centred; the title bar,
// footer and progress bar are full-window overlays outside that scaled box.
// The PDF page is the window: 1px of a 1050 x 700 window is 0.6763pt here.
// Measured in a 1050 x 700 window:
//   - slide box (body area): x 53..998, y 35..665
//   - first line of body text: line box top at y 70
//   - body text: 30.67px logical x 0.9 = 27.6px on screen  -> 18.67pt
//   - footer text at y 678..692, progress bar at y 695..700
//   - slide notes: 12px logical (10.8px), bottom-aligned at y 665
#let astate-body-size = 18.67pt
#let astate-code-inline = rgb("#4758AB") // Reveal's inline code colour
#let astate-margin-x = 35.8pt         // 53px
#let astate-margin-top = 48pt         // first body line where Reveal's is
#let astate-margin-bottom = 23.7pt    // body ends at 665px, as Reveal's does
#let astate-bar-height = 19.6pt       // 29px
#let astate-bar-inset = 25pt          // title text sits closer to the edge than the body
#let astate-note-size = 7.3pt         // 10.8px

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
// 0pt sits the marker on the baseline, as Reveal's list-style-image does.
#let astate-bullet(size, color) = box(
  width: size * 2,
  height: size * 2,
  baseline: 0pt,
  {
    place(top + left, square(size: size, fill: color))
    place(top + left, dx: size, square(size: size, fill: color))
    place(top + left, dy: size, square(size: size, fill: color))
  },
)

// Reveal's marker is the same small image at every level, drawn about 4.4pt
// wide on screen.
#let astate-bullet-1 = astate-bullet(2.2pt, astate-wine)
#let astate-bullet-2 = astate-bullet(2.2pt, astate-red)
#let astate-bullet-3 = astate-bullet(2.2pt, astate-lightred)
// Levels 4+ use the same marker as level 3.
#let astate-list-markers = (astate-bullet-1, astate-bullet-2, astate-bullet-3, astate-bullet-3, astate-bullet-3)

// Counter used by the show footnote.entry rule to detect the first entry on
// each page.  Reset to 0 in the page header so the count restarts per slide.
#let slide-note-fn-counter = counter("slide-note-fn-on-page")

// The note text itself, matching Reveal's `.footnotes`: small, plain, no rule.
#let slide-note-block(body) = block(width: 100%, {
  set text(size: astate-note-size)
  set par(leading: 0.45em, spacing: 0.6em)
  body
})

// slide-note: an unnumbered note at the bottom of the slide, appearing above
// any numbered footnotes on the page.
//
// Rendering strategy:
//   - The body is emitted as a metadata element so it can be queried by page
//     regardless of source order relative to any footnote calls.
//   - When numbered footnotes coexist, the show footnote.entry rule (below)
//     prepends the slide-note above the first entry.
//   - Otherwise it is a bottom *float*, so the body flows above it instead of
//     running underneath (Reveal positions it absolutely, which is the same
//     picture whenever the body is short enough not to reach it).  A float
//     only reserves space below content that comes after it, so the shared
//     filter moves each slide's note to the top of the slide.
#let slide-note(body) = {
  [#metadata(body)<slide-note>]

  context {
    let loc = here()
    let fn-count = query(footnote.entry).filter(e => e.location().page() == loc.page()).len()
    if fn-count == 0 {
      place(bottom + left, float: true, clearance: 0.6em, slide-note-block(body))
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

// A block pinned to the bottom of the slide (e.g. a course's `.pin-bottom`).
// Like a slide note it floats, so the body flows above it; the shared filter
// moves it to the top of the slide for that reason.
#let astate-float-clearance = 0.6em
#let astate-pinned(body) = {
  [#metadata(body)<astate-pinned>]
  place(bottom + left, float: true, clearance: astate-float-clearance, block(width: 100%, body))
}

// ---------------------------------------------------------------------------
// Block and span classes (filters/layout-helpers.lua emits the calls; the
// Reveal side is reveal-code-slides.scss).  Lengths are Reveal's CSS values
// converted at 1px = 0.6087pt (30.67px body text = 18.67pt).
// ---------------------------------------------------------------------------

// Typst's own `raw` font, with the math font for symbols it lacks.
#let astate-code-font = ("DejaVu Sans Mono", "New Computer Modern Math")
#let astate-border = rgb("#bbbbbb")         // --quarto-border-color
#let astate-hairline = 0.6pt                // 1px

// True inside a `.pin-right` box: blocks that normally fill the width (code
// blocks, `.codelike`) shrink to fit, as `width: fit-content` makes them.
#let astate-shrink = state("astate-shrink", false)
#let astate-fill-width() = if astate-shrink.get() { auto } else { 100% }

// `.pin-right`: the block, shrunk to fit, against the right edge; its lines
// stay left-aligned.
#let astate-pin-right(body) = align(right, box({
  set align(left)
  astate-shrink.update(true)
  body
  astate-shrink.update(false)
}))

// `.codelike` block: a verbatim-looking box in the code font.  `size: none`
// when the div has a size class of its own, which replaces the 0.8em.
#let astate-codelike(size: 0.8em, body) = context block(
  width: astate-fill-width(),
  inset: 3pt,
  radius: 0.2em,
  stroke: astate-hairline + astate-border,
  fill: white,
  {
    set text(font: astate-code-font)
    set text(size: size) if size != none
    // 1.33em line pitch: DejaVu's cap height is 0.73em.
    set par(leading: 0.6em, spacing: 0.6em, justify: false)
    body
  },
)

// `.codelike` span: inline code that still parses markup; unbreakable, like
// Reveal's `inline-block`.
#let astate-codelike-inline(body) = box(inset: (x: 0.2em), text(
  font: astate-code-font, size: 0.8em, fill: astate-code-inline, body))

// `.refbox`: small grey box set off from what precedes it (`tight`: not).
#let astate-refbox(tight: false, body) = block(
  width: 100%,
  above: if tight { auto } else { 1.6em },
  inset: 0.17em * 0.717,
  radius: 0.33em * 0.717,
  fill: rgb("#eeeeee"),
  text(size: 0.717em, body),
)

// `.rounded-box`: a thin rounded outline.  On a span the outline is drawn
// around the text's full height without moving the line, as CSS draws an
// inline border.
#let astate-rounded-box-inline(body) = box(
  inset: (x: 0.2em),
  outset: (top: 0.36em, bottom: 0.3em),
  radius: 0.2em,
  stroke: astate-hairline + astate-border,
  body,
)
#let astate-rounded-box(body) = block(
  width: 100%,
  inset: (x: 0pt, y: 0.4em),
  radius: 0.2em,
  stroke: astate-hairline + astate-border,
  body,
)

// `.indent-N`: 0.33in steps (31.7px).
#let astate-indent(n, body) = pad(left: n * 19.3pt, body)

// `.hypothetical`: lightly shaded "what if" box, with an optional title strip.
#let astate-hypothetical-color = rgb(95, 112, 143)
#let astate-hypothetical(heading: none, body) = block(
  width: 100%,
  above: 0.9em,
  below: 0.9em,
  radius: 0.25em,
  clip: true,
  fill: astate-hypothetical-color.transparentize(96%),
  {
    if heading != none {
      block(
        width: 100%,
        spacing: 0pt,
        // Typst's line box runs from cap height to baseline, CSS's from
        // ascender to descender: the extra inset makes up the difference.
        inset: (x: 0.35em, top: 0.28em, bottom: 0.23em),
        fill: astate-hypothetical-color.transparentize(90%),
        stroke: (bottom: (paint: astate-hypothetical-color.transparentize(75%),
          thickness: astate-hairline, dash: "dotted")),
        text(size: 0.65em, weight: "semibold", tracking: 0.03em,
          fill: rgb("#4f5d76"), heading),
      )
    }
    block(width: 100%, spacing: 0pt,
      inset: (x: 0.35em, top: if heading != none { 0.52em } else { 0.25em }, bottom: 0.25em),
      body)
  },
)

// Fit a slide's body on its page.
//
// Reveal never breaks a slide: a body a line too long runs to the slide's
// bottom edge, under its notes if need be.  The PDF keeps notes and pinned
// blocks clear of the body instead, so a slide that fits in Reveal can come
// up a line short here and spill onto a page of its own.  When the body is
// taller than the space left above the page's floats, it is scaled down to
// fit -- reflowed at the wider measure, so it shrinks no more than it must --
// by at most `astate-fit-min`.  A body too tall even for that is left alone
// and spills, as before.
#let astate-fit-min = 0.75
#let astate-fit(body) = context {
  let pg = here().page()
  let w = page.width - 2 * astate-margin-x
  let on-page = e => e.location().page() == pg
  let gap = astate-float-clearance.to-absolute()
  let floats = 0pt
  if query(footnote.entry).filter(on-page).len() == 0 {
    for n in query(<slide-note>).filter(on-page) {
      floats += measure(slide-note-block(n.value), width: w).height + gap
    }
  }
  for n in query(<astate-pinned>).filter(on-page) {
    floats += measure(block(width: 100%, n.value), width: w).height + gap
  }
  let avail = page.height - astate-margin-bottom - here().position().y - floats
  let h = measure(body, width: w).height
  let f = if h > 0pt { avail / h } else { 1 }
  if f >= 1 or f < astate-fit-min {
    body
  } else {
    scale(f * 100%, origin: top + left, reflow: true, block(width: w / f, body))
  }
}

// Slide numbers.  With `pdf-fragments: steps` one slide may span several
// pages; each page after its first carries an <astate-step> marker, and the
// numbers discount them so they count slides, as Reveal's `c/t` does.
#let astate-steps-through(p) = query(<astate-step>).filter(m => m.location().page() <= p).len()
#let astate-slide-number() = counter(page).get().first() - astate-steps-through(here().page())
#let astate-slide-total() = counter(page).final().first() - query(<astate-step>).len()

// The scarlet title bar: title on the left, `N / M` on the right.  Drawn with
// `place` so it does not occupy flow space, and over-wide with negative offsets
// so it bleeds to all three edges.
//
// `body` may be none, giving a bare bar with just the counter.  Section
// dividers use that: in Reveal the banner is the page's top border and is
// always present, so a divider there shows an empty bar rather than no bar.
#let slide-bar(body, black-strip: false) = {
  // Reset to body base so bar metrics are identical across `#` dividers,
  // `##` slides, and `---` continuations.
  set text(size: astate-body-size, fill: white, weight: "bold")
  place(
    top + left,
    dx: -astate-margin-x,
    dy: -astate-margin-top,
    block(
      width: 100% + 2 * astate-margin-x,
      height: astate-bar-height,
      fill: astate-red,
      inset: (x: astate-bar-inset),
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
            str(astate-slide-number())
              + " / "
              + str(astate-slide-total())
          ),
        )
      }
    )
  )
  if black-strip {
    place(
      top + left,
      dx: -astate-margin-x,
      dy: -astate-margin-top,
      rect(width: 100% + 2 * astate-margin-x, height: 4.7pt, fill: astate-black, stroke: none),
    )
  }
}

// A new slide with no heading of its own (`---`), inheriting the current title.
#let continuation-slide() = {
  pagebreak(weak: true)
  context slide-bar(slide-title.get())
}

// Fragment steps (`pdf-fragments: steps`): the filter writes a slide with
// fragments once per step.  Every copy after the first starts with
// `astate-step-slide()` instead of the slide's heading.  Numbered things on
// the slide (figures, equations, footnotes) would count again on each copy,
// so each copy resets them to their values where the slide's first copy
// began (marked by `astate-step-save()`).  Footnotes are the exception: that
// reset does not converge for them, so the filter counts the slide's notes and
// each copy steps the counter back by that many (`notes`).
#let astate-step-counters() = (
  counter(math.equation),
  ..(image, table, raw, "quarto-float-fig", "quarto-float-tbl", "quarto-float-lst")
    .map(k => counter(figure.where(kind: k))),
)
#let astate-step-save() = [#metadata(none)<astate-step-start>]

// `.semi-fade-out` (and `.fade-in-then-semi-out`) once past its step: Reveal
// drops it to half opacity.  Typst has no opacity for arbitrary content, so
// the text is faded instead; images are left as they are.
#let astate-semi-fade(body) = context {
  let fill = text.fill
  if type(fill) == color { set text(fill: fill.transparentize(50%)); body } else { body }
}

// Incremental lists.  An item not yet shown must lose its bullet or number
// too, but a list has one marker for all its items, and `#hide` on the item's
// body cannot reach it.  So in a list holding step items (wrapped in
// `astate-step-list` by the filter) every marker leaves a metadata mark, and
// a hidden item's body begins with an <astate-li-hidden> mark.  A marker is
// laid out just before its own body, so it is hidden exactly when the next
// mark after it is a hidden body.  The list itself is untouched, so its
// spacing is identical whichever items are shown.
#let astate-li-marker(m) = {
  [#metadata(none)<astate-li-marker>]
  context {
    let next = query(
      selector(<astate-li-marker>).or(<astate-li-hidden>).after(here(), inclusive: false))
    if next.len() > 0 and next.first().label == <astate-li-hidden> { hide(m) } else { m }
  }
}
// `numbering` and `start` replace the `set enum(...)` pandoc would emit for
// an ordered list, which would otherwise override these markers.
#let astate-step-list(numbering: "1.", start: 1, body) = {
  set list(marker: astate-list-markers.map(astate-li-marker))
  set enum(numbering: (..n) => astate-li-marker(std.numbering(numbering, ..n)), start: start)
  body
}
#let astate-step-slide(notes: 0) = {
  pagebreak(weak: true)
  [#metadata(none)<astate-step>]
  context slide-bar(slide-title.get())
  if notes > 0 { counter(footnote).update(n => n - notes) }
  context {
    let start = query(selector(<astate-step-start>).before(here())).last().location()
    for c in astate-step-counters() {
      c.update(c.at(start))
    }
  }
}

// The deck's `code-scale` option (1 = the theme's own code-block size).
#let astate-code-scale = state("astate-code-scale", 1)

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
  // Reveal: white, 1px #bbb border, 6px x 9px padding, 25.3px text on a
  // 31.6px line pitch (15.4pt on 19.25pt here).
  let bgcolor = white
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
  context block(fill: bgcolor, width: astate-fill-width(), inset: (x: 5.5pt, y: 4pt), radius: 0pt,
    stroke: 0.6pt + rgb("#bbbbbb"), context {
      // 0.6287em of the raw text size is Reveal's code-block text at
      // `code-scale: 1`; the deck's `code-scale` multiplies it, as the CSS
      // the shared filter emits does in Reveal.
      set text(size: 0.6287em * astate-code-scale.get())
      set par(leading: 0.45em)
      blocks
    })
  astate-in-code-block.update(false)
}

// Reveal's `r-stretch`, which Quarto puts on a slide's single top-level image:
// the image grows or shrinks to fit the slide's leftover height (and its
// width), ignoring any `width` given, and whatever follows it on the slide
// comes straight after it.
//
// The shared filter wraps the image and everything after it on the slide in
// this function, and labels the image <astate-stretch-img>.  The block takes
// the slide's remaining height; inside it, the rest of the content is
// measured without the image, and the image is scaled to what is left.
//
// The block keeps a paragraph gap above it.  Without it the image would start
// at the bottom of the text before it, and Typst sets that bottom at the
// baseline, so the image would cover the text's descenders.  The gap is weak
// spacing, so a slide that starts with the image loses it.
#let astate-stretch(body) = context block(width: 100%, height: 1fr, above: par.spacing, below: 0pt, layout(size => {
  let rest = measure(block(width: size.width, {
    show <astate-stretch-img>: none
    body
  })).height
  // The image's own paragraph adds a paragraph gap above and below it.
  let avail = size.height - rest - 2 * par.spacing.to-absolute()
  show <astate-stretch-img>: it => {
    let nat = measure(it)
    if nat.width == 0pt or nat.height == 0pt { return it }
    let s = calc.max(0.05, calc.min(size.width / nat.width, avail / nat.height))
    scale(s * 100%, reflow: true, it)
  }
  body
}))

// Callout box (matches Quarto's built-in Typst callout signature), drawn the
// way Reveal draws Quarto's callouts: 0.8em text, a 1px grey outline with a
// 4px coloured left edge, a pale tinted title row with dark semibold text and
// the coloured icon, and an untinted body.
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
    above: 9.7pt,
    below: 9.7pt,
    stroke: (left: 2.7pt + icon_color, rest: 0.6pt + rgb("#bbbbbb")),
    radius: 2.7pt,
    clip: true,
    inset: 0pt,
    {
      set text(size: 0.8em)
      block(
        width: 100%,
        spacing: 0pt,
        fill: color.mix((background_color, 50%), (white, 50%)),
        inset: (x: 0.5em, y: 0.75em),
        {
          if icon != none { text(fill: icon_color, icon); h(0.4em) }
          text(weight: "semibold", title)
        },
      )
      if body != [] {
        block(
          width: 100%,
          spacing: 0pt,
          fill: body_background_color,
          inset: (x: 0.5em, top: 0.7em, bottom: 0.45em),
          body,
        )
      }
    }
  )
}

// Footer text: the document's `footer` if it sets one (as Reveal shows it),
// else "course • deck title".
#let astate-footer-text(footer, course, decktitle, title) = {
  if footer != none { return footer }
  if course != none {
    course
    h(0.25em)
    sym.bullet
    h(0.25em)
  }
  if decktitle != none { decktitle } else if title != none { title }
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
  footer: none,
  code-scale: 1,
  body,
) = {
  astate-code-scale.update(code-scale)
  // Base page setup (3:2 aspect matching RevealJS 1050 x 700)
  set page(
    width: 250.5mm,
    height: 167mm,
    fill: astate-white,
    background: astate-inverse-background,
    margin: (top: astate-margin-top, bottom: astate-margin-bottom, x: astate-margin-x),
    numbering: none,  // Disable default page numbering
    header: context { slide-note-fn-counter.update(0) },
  )

  // Body size matches the text as Reveal shows it on screen (see the geometry
  // notes at the top of this file): Reveal's 30.67px body at its 0.9 slide
  // scale is 3.94% of the window height, which is 18.67pt on this page.
  //
  // Source Sans Pro is bundled with the extension (via `font-paths: [fonts]`)
  // to match Reveal's theme typeface with zero system-font warnings.
  set text(
    // Typst only falls back to fonts named here; the math font carries the
    // symbols the text fonts lack (e.g. the joins ⋈ ⟕ ⟖ ⟗).
    font: ("Source Sans Pro", "New Computer Modern Math"),
    size: astate-body-size,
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
          block(above: 0.3em, below: 0.4em, slide-note-block(notes.last().value))
          block(above: 0.3em, line(length: 30%, stroke: 0.5pt + luma(150)))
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
  //
  // Spacing follows Reveal's measured layout: lines 36px apart (24.3pt),
  // paragraphs 43px (29.2pt), list items 48px (32.5pt).  Typst measures
  // spacing from one baseline to the next line's cap height, so each value is
  // the pitch less one cap height (0.66em).
  set par(
    leading: 0.65em,
    spacing: 0.9em,
    justify: false,
  )

  // Code: Reveal's inline code is 0.875em; Typst draws raw text at 0.8em of
  // its surroundings, so scale it by 0.875 / 0.8.  Code blocks are built from
  // the same inline tokens and are scaled back down in Skylighting.
  show raw: set text(size: 1.09375em, font: astate-code-font)
  // Inline code is one colour in Reveal; Pandoc's highlighting would tint it
  // token by token.  Code blocks keep their highlighting.
  show raw.where(block: false): it => context {
    if astate-in-code-block.get() { it } else { text(fill: astate-code-inline, it) }
  }

  // Reveal has no "Bibliography" heading: the references go on the slide the
  // author titled for them.
  set bibliography(title: none)

  // Tables, as Reveal's theme draws them: body-size text, a rule under every
  // row and none between columns, a bold header, cells padded 6px x 15px.
  // Ascender/descender edges give each row the height of a CSS line box.
  set table(
    stroke: (x, y) => (bottom: 0.6pt + rgb("#222222")),
    inset: (x: 0.5em, y: 0.35em),
  )
  show table: set text(top-edge: "ascender", bottom-edge: "descender")
  show table: set par(leading: 0.05em)
  show table.cell.where(y: 0): set text(weight: "bold")

  // List styling with custom bullets
  // Levels 4+ will use the same marker as level 3
  set list(
    marker: astate-list-markers,
    // Reveal: marker 10.2pt in from the margin, text 18.3pt in.
    indent: 10.2pt,
    body-indent: 3.7pt,
    spacing: 1.08em,
  )

  set enum(
    numbering: "1.",
    indent: 10.2pt,
    body-indent: 0.4em,
    spacing: 1.08em,
  )

  // Space around a list as a whole, as Reveal's `ul` margins give it.
  show list: set block(above: 1.08em, below: 1.15em)
  show enum: set block(above: 1.08em, below: 1.15em)

  // Reveal steps each nested level 24.3pt in; the first level's indent above
  // only reaches 18.3pt for a nested list, so nested lists get more.  A `set`
  // inside the show rule styles the lists nested in this one, not this one.
  show list: it => { set list(indent: 16.2pt); it }
  show enum: it => { set enum(indent: 16.2pt); it }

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
    // Positions and sizes as Reveal shows its title slide: a 2.5em title in
    // the theme's text colour with its first line's cap height at 153pt,
    // then subtitle and authors at body size.
    v(153pt)
    align(center, {
      block(spacing: 0pt, {
        set par(leading: 0.42em)
        text(size: 2.5em, weight: "semibold", fill: rgb("#222222"), title)
      })
      if subtitle != none {
        v(28.4pt, weak: true)
        block(spacing: 0pt, text(size: 1em, fill: astate-black, subtitle))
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
        v(36pt, weak: true)
        for a in authors {
          text(size: 1em, fill: astate-black, a.name)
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
    place(top + left, dx: astate-margin-x, dy: 460pt,
      text(size: 9pt, fill: astate-gray, top-edge: "cap-height",
        astate-footer-text(footer, course, decktitle, title)))
    // Reveal's progress bar is there too, empty.
    place(bottom + left, rect(width: 100%, height: 3.4pt, fill: astate-gray, stroke: none))

    pagebreak()

    // Content slides with headers and footers
    set page(
      width: 250.5mm,
      height: 167mm,
      fill: astate-white,
      background: astate-inverse-background,
      margin: (top: astate-margin-top, bottom: astate-margin-bottom, x: astate-margin-x),
      numbering: none,
      header: context { slide-note-fn-counter.update(0) },
    )
  }

  // Footer and progress bar on every page but the title.  Drawn in the
  // foreground at fixed positions rather than in the page footer, whose
  // placement depends on the bottom margin: the body runs down to where
  // Reveal's does, so the margin is too small to hold them.  Reveal puts the
  // footer text at y 678..692 and the progress bar at 695..700 (of 700).
  set page(footer: none, foreground: context {
    let page-num = counter(page).get().first()
    let total-pages = counter(page).final().first()

    // Only on content slides (page > 1)
    if page-num > 1 {
      let progress = (astate-slide-number() - 2) / calc.max(1, astate-slide-total() - 2)

      place(
        top + left,
        dx: astate-margin-x,
        dy: 460pt,
        text(size: 9pt, fill: astate-gray, top-edge: "cap-height", astate-footer-text(footer, course, decktitle, title)),
      )

      place(left + bottom, {
        rect(width: 100%, height: 3.4pt, fill: astate-gray, stroke: none)
        place(left + top, rect(width: 100% * progress, height: 3.4pt, fill: astate-red, stroke: none))
      })
    }
  })

  body
}
