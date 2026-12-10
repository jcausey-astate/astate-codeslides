# A-State Slide Format Style Contract

This document is the specification for **both** A-State slide formats in
`astate-codeslides`:

- `astate_codeslides-revealjs` — `revealjs` format, realized in
  `_extensions/astate_codeslides/resources/reveal-code-slides.scss`
- `astate_codeslides-typst` — `typst` format (PDF), realized in
  `_extensions/astate_codeslides/typst/typst-template.typ`

Neither implementation is the spec; this file is. A deck authored against this
vocabulary must render equivalently in both. Where a feature cannot exist in one
format (animation, transitions, hover), that is stated explicitly rather than
left to drift.

Status legend: **OK** both sides agree · **TODO** not yet implemented on one or
both sides · **N/A** impossible in that format by nature.

---

## 1. Document structure

| Syntax | Meaning | Reveal | Typst |
|---|---|---|---|
| `#` | Section-divider slide: large centered scarlet title, no title bar, no footer | `.title-slide.level1` | `heading.where(level: 1)` |
| `##` | **New slide.** Title goes in the scarlet bar, not the body | `slide-level: 2` | `heading.where(level: 2)` |
| `---` | New slide, no title; inherits the previous slide's bar (if immediately before `#` or `##`, acts only as a separator and does not create a blank slide) | untitled `.slide.level2` | `horizontalrule` → `pagebreak()` |
| `###`+ | In-slide subheading, rendered in the body | `h3`… | `heading.where(level: >= 3)` |

A `##`-per-slide deck must produce the **same number of slides** in both
formats. `tools/slide-count.py` asserts this.

## 2. Slide geometry

Both formats are **3:2**, with matching content proportions so text sizing, line
wrapping, and projection legibility match across formats.

| | Reveal | Typst |
|---|---|---|
| Slide | 1050 × 700 | `250.5 × 167 mm` |
| Content column | Full slide width within Reveal's native `margin: 0.1` | Page width less `35.8pt` margins |
| Image height cap | `auto-stretch: true` for standalone figures | Same rule, emulated (`astate-stretch`) |

Reveal's default deck is 1050 × 700 (3:2), which keeps projected content large on
non-16:9 displays and preserves existing line wrapping. The Typst page matches
that 3:2 aspect (`250.5 × 167 mm`) and reproduces what Reveal *shows*, not its
logical layout: Reveal scales the 1050 × 700 slide to 90% inside the window
(`margin: 0.1`) while its title bar, footer and progress bar span the full
window. Treating the PDF page as that window (1px = 0.6763pt), measured in a
1050 × 700 window:

| | Reveal (window px) | Typst |
|---|---|---|
| Body text | 30.67px × 0.9 | `18.67pt` |
| Body area | x 53–998, y 35–665 | margins `x: 35.8pt`, `bottom: 23.7pt`; first line where Reveal's is |
| Title bar | 29px | `19.6pt` |
| Footer / progress | y 678–692 / 695–700 | fixed in the page foreground |
| Slide notes (`.footnotes`) | 12px × 0.9, bottom of the body area | `7.3pt`, bottom float |
| Lists | text 27px in, items 48px apart | `18.3pt` in, items `32.5pt` apart |

`typst/typst-template.typ` keeps these as `astate-*` constants at the top of the file.

Reveal keeps `auto-stretch: true` so standalone figures expand to fill the
available slide height, while inline/non-stretched images default to `50%` width
unless given an explicit size class or `width="N%"`. Typst applies Quarto's same
rules (one image on the slide, alone in a top-level paragraph, no `.nostretch`,
no height) and sizes that image to the space left after the rest of the slide.

## 3. Chrome

| Element | Reveal | Typst |
|---|---|---|
| Top bar | Scarlet band, slide title, home-button logo, `N / M` | Scarlet band, slide title, `N / M` |
| Home button | Logo navigates up one level | N/A — no navigation in a PDF |
| Footer | `footer` if set, else `course • decktitle` | Same |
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
`.smaller` (0.80em block, for dense content).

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
| `.smaller` | 0.80em |
| `.aside` | Grey filled, italic, supplementary box |
| `.aside-small` | Small muted note anchored at the slide bottom |
| `.footnotes` | Unnumbered small note at the slide bottom; sits above any numbered footnotes. In Typst it reserves its own space, so the body cannot run underneath it |
| `.nolines` | Table with no rules at all |
| `.center` | Centred contents; on a span, a centred line of its own (`.center-inline` keeps it in its line). A centred table moves as a whole; its cells stay left-aligned |
| `.left-bar-<color>` | Colour bar down the left edge (red, blue, green, yellow, orange, purple, black, gray/grey); on a block or span |
| `.space-above-<N>`, `.space-below-<N>` | Replace the space above / below a block, image, or code block with N em (`05` = 0.5, `075` = 0.75, `1`, `15` = 1.5, `175` = 1.75, `2`–`10`) |
| `.pin-bottom` | Pinned to the bottom of the slide, above any notes. Reveal positions it absolutely; Typst floats it, so the body cannot run underneath it |
| `.pin-right` | Shrunk to fit and pushed against the right edge; its lines stay left-aligned. On a `.column`, applies to each block in it; also works on a code block |
| `.codelike` | Block: looks like a plain code block (code font, 0.8em, 1.33em lines, thin border) but parses markdown; write it as a line block (`\| ` lines) to keep line breaks and indentation. Span: inline-code look, unbreakable. A size class on the same element replaces the 0.8em |
| `.refbox` | Small (0.717em) grey rounded box, with extra space above; `.tight` drops that space |
| `.rounded-box` | Thin rounded outline around a span or block |
| `.nowrap` | (span) No line breaks inside |
| `.indent`, `.indent-1` … `.indent-5` | Left padding in 0.33in steps |
| `.hypothetical` | Lightly shaded slate-blue box for "what if" material; an opening heading (`###`) or `[Title]{.heading}` becomes a title strip |
| `.r-stack` | Reveal stacks its children in one place; Typst shows the final state: the layers still visible after the last fragment, overlaid |

**Code size.** `code-scale: N` in a deck's (or project's) metadata scales
code blocks by N in both formats (default 1).

## 8. Images

Standalone figures fill the available slide height (Reveal via `auto-stretch`,
Typst by the same rules; other images are capped to `110mm` at `100%` width). In Reveal, inline/non-stretched images
default to `50%` width; `.right` defaults to `50%` width in both formats.
Explicit size classes or `width="N%"` override:

| Class | Width |
|---|---|
| `.full` | 100% |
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
