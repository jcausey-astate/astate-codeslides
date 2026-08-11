# A-State Code Slides Format

A Quarto `revealjs` format for code-heavy lecture slides, with A-State branding
and a set of authoring shortcuts layered on top of vanilla Quarto.

## Installing

```bash
quarto use template jcausey-astate/astate-codeslides
```

This will install the extension and create an example qmd file that you can use as a starting place for your article.

## Using

In a slide deck:

```yaml
---
title: "Lecture Title"
course: "CS 1114 — Introduction to Programming"
format: astate_codeslides-revealjs
---
```

`course` is rendered in the footer bar. `textbook` (optional) is rendered on the
title slide with a 📚 marker. Slide level is 2, so each `##` starts a new slide.

Place Quarto revealjs format slide decks in the "content" directory (or change `contents: "content/*.qmd"`) in the "template.qmd" file to point to your actual slides directory.

## Example

Here is the source code for a minimal sample document: [template.qmd](template.qmd).

You should probably save this as your "index.qmd" or similar -- it should probably be the first page shown when you load your site.

---

## What this format adds

### Branding and chrome

- Scarlet top bar, A-State logo, and a footer showing the deck's `course` field.
- The slide title is repeated in a persistent header banner (via
  [reveal-header](https://github.com/shafayetShafee/reveal-header)).
- The header logo is a **home button** — clicking it navigates up one level, back
  to the deck index built by `template.qmd`.
- A custom title slide supporting `subtitle`, `textbook`, `author`, `institute`,
  and `date`.
- A `@media print` block that scales slides to fill the page and hides chrome.

### Code

- `.clean` / `.noborder` — strip the border from a code block.
- `.noscroll` — let a long block overflow instead of scrolling.
- `.algorithm` — blue left rule; block quotes inside it render as monospace
  pseudocode, preserving newlines while still allowing bold and italics.
- `.syntax` — italic grammar/syntax specifications; `.pseudo` marks placeholder
  text within them.
- Line focus via [codefocus](https://github.com/reuning/codefocus)
  (`data-code-focus`), restyled to keep unfocused lines fully legible.
- In `bash` blocks, leading `$`/`>` prompts are excluded from selection so
  copying gets just the command, and the copy button is hidden.
- Code blocks are capped at `66vh` and scroll internally.

### Text and emphasis

- `**_term_**`:  Key Term - bold *outside*, italic *inside* — renders as a blue **key
  term**; `[term]{.term}` does the same explicitly.
  - `***term***` also renders as a Key Term.
  - `_**text**_` (italic outside, bold inside) stays plain bold-italic. Use it
    when you want emphasis without the key-term styling.
- Colors: `.red` `.blue` `.lightblue` `.green` `.orange` `.purple` `.grey`
- Background highlights: `.highlight-red` `.highlight-green` `.highlight-blue`
  `.highlight-orange` `.highlight-yellow` (and `.bg-highlight-*` aliases).
- Semantic blocks: `.example` `.example-good` `.example-bad` `.brightquote`
- `.tt` / `.mono` for monospace, `.bold` for bolder weight.

### Sizing

- Named sizes use the LaTeX names, anchored at `.normalsize` = 1em.
  **These are case-sensitive**, exactly as in LaTeX: `.large`, `.Large`, and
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
  equivalent.
- Numeric: `.small-40` … `.small-95` sets size to that percentage of normal
  (`.small-70` = 0.70em); `.large-5` … `.large-90` sets size that percentage
  *above* normal (`.large-25` = 1.25em).
- `.tight` and `.morespace` adjust spacing between paragraphs and list items.

### Layout

- `.pull-left` / `.pull-right` — paired half-width floats.
- `.left-column` / `.right-column` / `.left-column-grey` — full-height columns.
- `.vertical-center` / `.middle` — vertically center content on the slide.
- `.inverse` — dark slide.
- `img.right` — float an image right at half width.
- `.nolines` — table with no rules at all.

### Notes and footnotes

- `.aside-small` for small, bottom-anchored asides.
- Footnotes are shrunk and pinned to the bottom of the slide; unnumbered
  footnotes are supported via a `.footnotes` div or span.
