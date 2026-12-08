# A-State Slide Format Style Contract

This document is the specification for **both** A-State slide extensions:

- `astate-codeslides` — `revealjs` format, realized in
  `_extensions/astate_codeslides/resources/reveal-code-slides.scss`
- `astate-cs-pdf-slides` — `typst` format, realized in
  `_extensions/astate-cs-pdf/typst-template.typ`

Neither codebase is the spec; this file is. A deck authored against this
vocabulary must render equivalently in both. Where a feature cannot exist in one
format (animation, transitions, hover), that is stated explicitly rather than
left to drift.

**This file is duplicated verbatim in both repositories.** Change it in one and
copy it to the other in the same commit pair.

Status legend: **OK** both sides agree · **TODO** not yet implemented on one or
both sides · **N/A** impossible in that format by nature.

---

## 1. Document structure

| Syntax | Meaning | Reveal | Typst |
|---|---|---|---|
| `#` | Section-divider slide: large centered scarlet title, no title bar, no footer | `.title-slide.level1` | `heading.where(level: 1)` |
| `##` | **New slide.** Title goes in the scarlet bar, not the body | `slide-level: 2` | `heading.where(level: 2)` |
| `---` | New slide, no title; inherits the previous slide's bar | untitled `.slide.level2` | `horizontalrule` → `pagebreak()` |
| `###`+ | In-slide subheading, rendered in the body | `h3`… | `heading.where(level: >= 3)` |

A `##`-per-slide deck must produce the **same number of slides** in both
formats. `tools/slide-count.py` asserts this.

## 2. Slide geometry

Both formats are **16:9**, with the same content column, so a width means the
same thing in each. `tools/image-parity.py` checks this from real output.

| | Reveal | Typst |
|---|---|---|
| Slide | 1244 × 700 | `presentation-16-9` (297 × 167 mm) |
| Content column | 90.24% of slide width, centred | 90.24% (page width less the `x: 2em` margin) |
| Image height cap (`.full`) | 66% of slide height | 66% (110 mm) |

Reveal's default deck is 1050 × 700, which is 3:2. Nothing can be matched across
two different slide aspects, so the deck is widened to 1244 rather than
shortened — shortening would have changed how much text fits on a slide and
thrown off the body size calibrated in §11.

`auto-stretch` is off in the Reveal format. Quarto otherwise adds `.r-stretch`
to an image that is alone on a slide, and Reveal then writes an **inline**
width and height onto it, which overrides every size class — `.medium`,
`.small` and `.tiny` all rendered at the same width.

## 3. Chrome

| Element | Reveal | Typst |
|---|---|---|
| Top bar | Scarlet band, slide title, home-button logo, `N / M` | Scarlet band, slide title, `N / M` |
| Home button | Logo navigates up one level | N/A — no navigation in a PDF |
| Footer | `course • decktitle` | `course • decktitle` |
| Progress | Built-in `progress` element, scarlet on grey | `rect` progress bar, scarlet on grey |
| Title slide | `partials/title-slide.html` | `template()` title branch |

Title slide fields, both formats: `title`, `subtitle`, `textbook` (📚 marker),
`author`, `institute`, `date`, `course`.

Metadata: `course` (footer), `decktitle` (footer, defaults to `title`),
`textbook` (title slide).

## 4. Color tokens

These are the canonical values. Both implementations carry them literally;
`tools/check-tokens.py` verifies neither has drifted from this table.

| Token | Hex | Used by |
|---|---|---|
| scarlet | `#CC092F` | chrome, `.red` |
| wine | `#990022` | bullet marker level 1 |
| lightred | `#E64068` | bullet marker level 3 |
| black | `#000000` | body text |
| grey | `#6B6E6C` | `.grey`, `.gray`, chrome text |
| text-muted | `#5A5A5A` | blockquotes, captions, asides |
| key-term | `#0000FF` | `**_term_**`, `.term`, `dt` |
| key-term-inverse | `#7CC4FF` | key terms on `.inverse` slides |
| green | `#22AA22` | `.green` |
| blue | `#1A5490` | `.blue` |
| lightblue | `#6495ED` | `.lightblue` |
| orange | `#FF8C00` | `.orange` |
| purple | `#9370DB` | `.purple` |
| yellow | `#FFD700` | `.yellow` |
| inverse-bg | `#272822` | `.inverse` slide background |

> **Note:** `key-term` is deliberately *not* the same blue as `.blue`. Key terms
> keep pure blue to preserve the appearance of existing decks, while `.blue`
> uses the curated palette value. If they should be unified, change the
> `key-term` token here and in both implementations — it is a single token by
> design.

### Highlight backgrounds

| Class | Hex |
|---|---|
| `.highlight-red` | `#FFE0E6` |
| `.highlight-green` | `#E0FFE0` |
| `.highlight-blue` | `#D6F5FF` |
| `.highlight-orange` | `#FFE8CC` |
| `.highlight-purple` | `#F0E6FF` |
| `.highlight-grey` | `#E8E8E8` |
| `.highlight-yellow` | `#FFFACD` |

`.bg-highlight-*` is an alias for every `.highlight-*`. `.highlight` alone means
`.highlight-yellow`.

## 5. Text and emphasis

| Syntax / class | Meaning |
|---|---|
| `**_term_**`, `***term***`, `[term]{.term}`, `[term]{.keyterm}` | Key term: bold + italic, `key-term` color |
| definition-list term (`dt`) | Key term |
| `_**text**_` | Plain bold-italic — **not** a key term. Order matters |
| `.red .green .blue .lightblue .orange .purple .grey .gray .yellow` | Foreground color |
| `.highlight-*`, `.bg-highlight-*`, `.highlight` | Background highlight |
| `.tt`, `.mono` | Monospace |
| `.bold` | Bolder weight |

## 6. Size ladder

LaTeX names, anchored at `.normalsize` = 1em, **case-sensitive**: `.large`,
`.Large`, `.LARGE` are three different sizes.

| Class | Size | | Class | Size |
|---|---|---|---|---|
| `.tiny` | 0.400em | | `.large` | 1.200em |
| `.scriptsize` | 0.500em | | `.Large` | 1.440em |
| `.footnotesize` | 0.600em | | `.LARGE` | 1.728em |
| `.small` | 0.700em | | `.huge` | 2.074em |
| `.normalsize` | 1.000em | | `.Huge` | 2.488em |
| | | | `.HUGE` | 2.728em |

At and above `.normalsize` these are LaTeX's own values for a 10pt base. Below
it they step evenly by 0.1 instead: LaTeX's below-normal steps are too tight to
be useful on a slide, where `.small` needs to be a real reduction.

`.larger` (1.50em) predates this ladder and has no LaTeX equivalent.

Numeric: `.small-40` … `.small-95` = that percentage of normal.
`.large-5` … `.large-90` = that percentage *above* normal.

Spacing: `.tight` (compress paragraphs and list items), `.morespace` (expand),
`.smaller` (0.85em block, for dense content).

> **Name collision:** `.small`, `.large` and `.tiny` mean *text size* on a span
> or div, and *image size* on an image (§7). The two never apply to the same
> element, so both meanings coexist; `.img-small`, `.img-large`, `.img-tiny`
> are unambiguous aliases for the image sense.

## 7. Blocks

| Class | Meaning |
|---|---|
| `.example` | Light blue tinted block |
| `.example-good` | Light green tinted block |
| `.example-bad` | Light scarlet tinted block |
| `.brightquote` | Orange tinted block |
| `.algorithm` | Blue left rule; blockquotes inside render as monospace pseudocode, preserving newlines while still allowing bold and italic |
| `.syntax` | Italic grammar/syntax specification in the code font |
| `.pseudo` | Placeholder text inside a `.syntax` block |
| `.inverse` | Dark slide, on a `##` or `#` heading: whole slide `inverse-bg`, white text, key terms `key-term-inverse` (`#7CC4FF`), inline code `#FFA07A`; divider titles stay scarlet, code blocks keep their colours. A `---` continuation is not dark. |
| `.smaller` | 0.85em |
| `.aside` | Grey filled, italic, supplementary box |
| `.aside-small` | Small muted note anchored at the slide bottom |
| `.footnotes` | Unnumbered note at the slide bottom, styled like a footnote entry; sits above any numbered footnotes |
| `.nolines` | Table with no rules at all |

## 8. Images

Default: **100% width**, centered, preserving aspect ratio, capped to the
available content height.

| Class | Width |
|---|---|
| `.full` / default | 100% |
| `.large` / `.img-large` | 80% |
| `.medium` | 60% |
| `.small` / `.img-small` | 40% |
| `.tiny` / `.img-tiny` | 25% |
| `width="N%"` | custom |

Alignment: `.left`, `.center` (default), `.right`.

## 9. Layout

| Class | Meaning |
|---|---|
| `.columns` / `.column width="N%"` | Multi-column; nesting supported |
| `.pull-left` / `.pull-right` | Paired 47% half-width |
| `.left-column` / `.right-column` | Full-height column |
| `.left-column-grey` | Full-height column, grey text |
| `.vertical-center` / `.middle` | Vertically center on the slide |

## 10. Code

| Class / attribute | Reveal | Typst |
|---|---|---|
| `.clean`, `.noborder` | Strip the code-block border | Same |
| `.noscroll` | Overflow instead of scrolling | N/A — PDF pages never scroll |
| `code-line-numbers="3-5"` | Highlight those lines | Highlight those lines. Reveal walks `\|`-separated groups as reveal steps; the PDF highlights the union of every group at once |
| `data-code-focus` (codefocus) | Progressive line focus | Flattened: all focused lines highlighted at once |
| `bash` blocks | Leading `$`/`>` excluded from selection, copy button hidden | N/A — no selection or copy in a PDF |

Code blocks are capped at 66vh in Reveal and scroll internally; in Typst they
are capped to the content height.

## 11. Reveal-only features and their PDF fallbacks

These have no PDF equivalent. The Typst side must **flatten** them, never leak
markup or literal markers into the output.

| Feature | PDF behavior |
|---|---|
| `::: {.incremental}`, `.fragment`, `.fragment.highlight-*` | Rendered all at once, statically |
| `. . .` pause marker | Dropped |
| `::: {.notes}` speaker notes | Dropped |
| Slide transitions, animations, autoplay | Dropped |
| Hover, tooltips, external links opening in a new window | Links remain, behavior dropped |
