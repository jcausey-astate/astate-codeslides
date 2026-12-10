# A-State Code Slides Format

A Quarto extension contributing both a `revealjs` format
(`astate_codeslides-revealjs`) and a Typst-backed PDF format
(`astate_codeslides-typst`) for code-heavy lecture slides, with A-State
branding and a shared authoring vocabulary layered on top of vanilla Quarto.

**Both formats implement the same authoring vocabulary**, specified in
[STYLE-CONTRACT.md](STYLE-CONTRACT.md), so a single deck renders equivalently
in RevealJS and as a print-ready PDF — author and preview in Reveal, then render
or flip `format:` to `astate_codeslides-typst` when you want PDF slides.

## Installing

Add the extension to an existing Quarto project:

```bash
quarto add jcausey-astate/astate-codeslides
```

Or install it with a starter site template:

```bash
quarto use template jcausey-astate/astate-codeslides
```

## Using

Render to RevealJS (or Typst PDF, or both at once):

```yaml
---
title: "Lecture Title"
course: "CS 1114 — Introduction to Programming"
format:
  astate_codeslides-revealjs: default
  astate_codeslides-typst: default
---
```

Place slide decks in the `content` directory, or change `contents:` in
`template.qmd` to point at wherever your slides live.

## Slide structure

| Syntax | Result |
|---|---|
| `#` | Section-divider slide: large centred scarlet title |
| `##` | **New slide.** The title goes in the scarlet banner, not the body |
| `---` | New slide with no title; inherits the previous slide's banner |
| `###`+ | Subheading inside the slide |

## Metadata

`title`, `subtitle`, `author`, `institute`, `date`, `textbook` (shown on the
title slide with a 📚 marker), `course` (footer), and `decktitle` (footer,
defaults to `title`).

## Chrome

- Scarlet banner across the top carrying the slide's own title, the home-button
  logo, and an `N / M` counter.
- Footer showing `course • decktitle`, with a scarlet progress bar along the
  bottom edge.
- The banner logo is a **home button** — clicking it goes up one level, back to
  the deck index built by `template.qmd`. The PDF format has no navigation
  chrome, which is the one place the two formats deliberately differ.
- A `@media print` block that scales slides to fill the page and hides chrome.

## What this format adds

Every class below is specified in [STYLE-CONTRACT.md](STYLE-CONTRACT.md) and
behaves the same way in the PDF format.

### Text and emphasis

- `**_term_**`, `***term***`, `[term]{.term}` and definition-list terms all
  render as a **key term**: bold, italic, blue. Order matters — `_**text**_` is
  plain bold-italic, not a key term.
- Colours: `.red` `.green` `.blue` `.lightblue` `.orange` `.purple` `.grey`
  `.yellow`
- Highlights: `.highlight-red` `-green` `-blue` `-orange` `-purple` `-grey`
  `-yellow`, with `.bg-highlight-*` as aliases
- `.tt` / `.mono` for monospace, `.bold` for bolder weight

### Sizing

Named sizes use the LaTeX names, anchored at `.normalsize` = 1em.
**These are case-sensitive**, exactly as in LaTeX: `.large`, `.Large` and
`.LARGE` are three different sizes.

| Class | Size | LaTeX (10pt base) |
|---|---|---|
| `.tiny` | 0.400em | — |
| `.scriptsize` | 0.500em | — |
| `.footnotesize` | 0.600em | — |
| `.small` | 0.700em | — |
| `.normalsize` | 1.000em | 10pt |
| `.large` | 1.200em | 12pt |
| `.Large` | 1.440em | 14.4pt |
| `.LARGE` | 1.728em | 17.28pt |
| `.huge` | 2.074em | 20.74pt |
| `.Huge` | 2.488em | 24.88pt |
| `.HUGE` | 2.728em | 27.28pt |

At and above `.normalsize` these are LaTeX's own values. Below it they step
evenly by 0.1 instead — LaTeX's below-normal steps are too tight to be useful
on a slide, where `.small` needs to be a real reduction.

`.larger` (1.50em) is retained from before the ladder and has no LaTeX
equivalent. Numeric forms: `.small-40`…`.small-95` set size to that percentage
of normal; `.large-5`…`.large-90` set it that percentage *above* normal.
`.tight`, `.morespace` and `.smaller` adjust density.

### Code

- `.clean` / `.noborder` — strip the border from a code block.
- `.noscroll` — let a long block overflow instead of scrolling.
- `.algorithm` — blue left rule; block quotes inside render as monospace
  pseudocode, one line per source line, while still allowing bold and italics.
- `.syntax` — italic grammar/syntax specifications; `.pseudo` marks placeholder
  text within them.
- `code-line-numbers="3-5"` highlights those lines, and line focus is available
  via [codefocus](https://github.com/reuning/codefocus) (`data-code-focus`).
- In `bash` blocks, leading `$`/`>` prompts are excluded from selection so
  copying gets just the command, and the copy button is hidden.
- Code blocks are capped at `66vh` and scroll internally.
- `code-scale: 1.5` (deck or project metadata) makes code blocks 1.5× the
  theme's size in both formats.
- `.codelike` — a block that looks like plain code but still parses markdown
  (write its lines as a line block, `| ...`); on a span, an inline-code look.

### Blocks

`.example` `.example-good` `.example-bad` `.brightquote` — tinted blocks.
`.aside` — a filled supplementary box. `.aside-small` — a small muted note at
the bottom of the slide. `.footnotes` — an unnumbered note at the bottom.
`.refbox` — a small grey box for forward references (`.tight`: no extra space
above). `.rounded-box` — a thin rounded outline. `.hypothetical` — a shaded
"what if" box; an opening `###` heading becomes its title strip.
`.inverse` — dark slide; put it on the slide's heading
(`## Title {.inverse}`). `.nolines` — a table with no rules at all.

### Images

Centred and full width by default, capped to 66% of the slide height.
Both formats use a 16:9 slide and the same content column, so a width
means the same thing in each.

| Class | Width |
|---|---|
| `.full` (default) | 100% |
| `.large` / `.img-large` | 80% |
| `.medium` | 60% |
| `.small` / `.img-small` | 40% |
| `.tiny` / `.img-tiny` | 25% |

Alignment: `.left`, `.center` (default), `.right`.

### Layout

`.columns` with `.column width="N%"` (a column without a width is sized to
its content), `.pull-left` / `.pull-right`,
`.left-column` / `.right-column` / `.left-column-grey`, and
`.vertical-center` / `.middle`.

`.center` centres a block or span. `.left-bar-<color>` draws a colour bar down
the left edge. `.space-above-<N>` / `.space-below-<N>` set the space around a
block (`05` = 0.5em, `075`, `1`, `15`, `175`, `2`–`10`). `.pin-bottom` pins a
block (e.g. a "SQLite3" note) to the bottom of the slide. `.pin-right` pushes a block
(shrunk to fit) against the right edge; on a `.column`, each block in it.
`.indent` / `.indent-N` indent a block in 0.33in steps. `.nowrap` keeps a span
on one line.

The PDF lays each slide out as Reveal shows it; a slide body slightly too tall
for its page (Reveal would run it to the slide's edge, under its notes) is
shrunk a little to fit rather than spilling onto a page of its own.

### Notes and footnotes

Footnotes are shrunk and pinned to the bottom of the slide. Unnumbered
footnotes are supported via a `.footnotes` div or span. In the PDF a note
reserves its own space, so the slide body never runs underneath it.

## Reveal-only features

`::: {.incremental}`, `.fragment`, the `. . .` pause marker, `::: {.notes}`
speaker notes, transitions and animations work here and are flattened or
dropped in the PDF rather than leaking into it.

### Fragments in the PDF

By default the PDF shows each slide as it looks after its last reveal step,
which suits handouts. To present from the PDF, set

```yaml
pdf-fragments: steps
```

in the deck's front matter, in `_quarto.yml` (top level or under the
`astate_codeslides-typst` format), or for one render with
`-M pdf-fragments:steps`. A slide with `.fragment`s then becomes one page per
step, in Reveal's order (`fragment-index` groups first, then the rest in
document order), starting from a page with no fragment shown. Hidden
fragments keep their space, so nothing moves between pages, and the slide
number counts slides, not pages.

Per step: entrances appear at their step; `.fade-out` disappears;
`.fade-in-then-out` / `.current-visible` show only at their step;
`.highlight-red` (etc.) recolours its text from its step on, and
`.highlight-current-*` only at it; `.strike` strikes through from its step;
`.semi-fade-out` fades its text from its step (images are not faded), and
`.fade-in-then-semi-out` appears and then fades; `.grow` / `.shrink` scale a
block from its step without moving anything around it (on an inline span
they do nothing, as in Reveal). Footnote text shows from the first step, as
in Reveal, where it sits outside the fragment; only its marker waits.
`## Title {.no-steps}` keeps one slide in its final state, and `#` section
dividers are never split.

Incremental lists (`incremental: true`, or a list inside `::: incremental`,
but not inside `::: nonincremental`) step one item at a time, nested items
included; an item not yet shown hides its bullet or number too. Each `. . .`
pause starts a new step, at the top level of a slide or inside a div or
column, as Pandoc does for Reveal. `.r-stack` layers
appear in turn, overlaid. Set `incremental` at the top level or under the
Typst format: if it is set only under the revealjs format, the PDF never
sees it.

Stepped highlighting, `code-line-numbers="|1-2|4"`, starts with the first
group and moves the highlight one group per step; a `fragment-index` on the
block gives its steps that index and the ones after it, as in Reveal.
codefocus works too: while a fragment with `data-code-focus="2-3"` is the
current step, those lines of the slide's first code block (or the
`data-code-block="N"`-th) are highlighted. In the default final-state PDF,
every group of a stepped highlight is highlighted at once.

## Known limitations

- Leading indentation inside an `.algorithm` quote is lost — pandoc strips it
  from the document before either format sees it.

## Example

A minimal starting document: [template.qmd](template.qmd). Save it as
`index.qmd` or similar — it should be the first page shown when the site loads.
