--[[
Shared class vocabulary for the A-State slide formats.

This file is shared by both the `revealjs` and `typst` formats in
`astate-codeslides`, and implements the vocabulary specified in
`STYLE-CONTRACT.md`.  For typst it emits raw Typst; for revealjs the SCSS theme
does the styling, so the filter only normalises class aliases and rewrites
`.aside` so both sides see one spelling.

Wrapping, not stringifying
--------------------------
Styled content is wrapped between two raw markers with the original content
untouched in between:

    #text(fill: ...)[  <original inlines, written by pandoc>  ]

The earlier filters called pandoc.utils.stringify on the content first, which
flattens it to plain text: `[a **bold** word]{.red}` lost its bold, inline code
and links inside a coloured span were destroyed, and a definition body
containing a list collapsed into a run-on paragraph.
]]--

-- Tokens, per STYLE-CONTRACT.md section 4.
local colors = {
  red       = '#CC092F',
  green     = '#22AA22',
  blue      = '#1A5490',
  lightblue = '#6495ED',
  orange    = '#FF8C00',
  purple    = '#9370DB',
  grey      = '#6B6E6C',
  gray      = '#6B6E6C',
  yellow    = '#FFD700',
}

local highlights = {
  red    = '#FFE0E6',
  green  = '#E0FFE0',
  blue   = '#D6F5FF',
  orange = '#FFE8CC',
  purple = '#F0E6FF',
  grey   = '#E8E8E8',
  gray   = '#E8E8E8',
  yellow = '#FFFACD',
}

local KEY_TERM = '#0000FF'
local KEY_TERM_INVERSE = '#7CC4FF'
local TEXT_MUTED = '#5A5A5A'

-- Size ladder, per STYLE-CONTRACT.md section 6.  LaTeX names at and above
-- normalsize; below it the steps are even tenths, because LaTeX's below-normal
-- steps are too tight to be a real reduction on a slide.
local sizes = {
  tiny         = 0.400,
  scriptsize   = 0.500,
  footnotesize = 0.600,
  small        = 0.700,
  normalsize   = 1.000,
  large        = 1.200,
  Large        = 1.440,
  LARGE        = 1.728,
  huge         = 2.074,
  Huge         = 2.488,
  HUGE         = 2.728,
  larger       = 1.500,
  smaller      = 0.800,
}

-- Tinted semantic blocks.  Reveal draws these as translucent overlays; these
-- are the same colours composited onto white, so both formats match on a white
-- slide.
local block_fills = {
  ['example']      = '#E6F3F8',
  ['example-good'] = '#D2F5B9',
  ['example-bad']  = '#F7DAE0',
  ['brightquote']  = '#FFE9BF',
}

-- Class aliases, normalised so both formats see one spelling.
local alias = {
  ['bg-highlight-red']    = 'highlight-red',
  ['bg-highlight-green']  = 'highlight-green',
  ['bg-highlight-blue']   = 'highlight-blue',
  ['bg-highlight-orange'] = 'highlight-orange',
  ['bg-highlight-purple'] = 'highlight-purple',
  ['bg-highlight-grey']   = 'highlight-grey',
  ['bg-highlight-yellow'] = 'highlight-yellow',
  ['highlight']           = 'highlight-yellow',
  ['gray']                = 'grey',
  ['keyterm']             = 'term',
  ['noborder']            = 'clean',
  ['mono']                = 'tt',
}

local is_typst = FORMAT:match('typst') ~= nil

local function normalise(classes)
  local seen, out = {}, pandoc.List()
  for _, c in ipairs(classes) do
    local n = alias[c] or c
    if not seen[n] then
      seen[n] = true
      out:insert(n)
    end
  end
  return out
end

-- Wrap inlines between raw typst markers, preserving the content itself.
local function wrap_inlines(open, content, close)
  local out = pandoc.List({ pandoc.RawInline('typst', open) })
  out:extend(content)
  out:insert(pandoc.RawInline('typst', close or ']'))
  return out
end

-- Wrap blocks between raw typst markers, preserving the content itself.
local function wrap_blocks(open, content, close)
  local out = pandoc.List({ pandoc.RawBlock('typst', open) })
  out:extend(content)
  out:insert(pandoc.RawBlock('typst', close or ']'))
  return out
end

local function has(classes, name)
  for _, c in ipairs(classes) do
    if c == name then return true end
  end
  return false
end

-- Named size, or the numeric `.small-NN` / `.large-NN` forms.
local function size_of(classes)
  for _, c in ipairs(classes) do
    if sizes[c] then
      return sizes[c]
    end
    local down = c:match('^small%-(%d+)$')
    if down then
      return tonumber(down) / 100
    end
    local up = c:match('^large%-(%d+)$')
    if up then
      return 1 + tonumber(up) / 100
    end
  end
  return nil
end

-- Build the argument list for a Typst `text(...)` call from a set of classes.
-- Properties compose, so `[x]{.red .large .bold}` is one call with three args.
local function text_args(classes)
  local args = pandoc.List()
  local size = size_of(classes)
  if size then
    args:insert(string.format('size: %sem', size))
  end
  for name, value in pairs(colors) do
    if has(classes, name) then
      args:insert('fill: rgb("' .. value .. '")')
      break
    end
  end
  if has(classes, 'bold') then
    args:insert('weight: "bold"')
  end
  if has(classes, 'tt') then
    args:insert('font: "DejaVu Sans Mono"')
  end
  return args
end

local function key_term(content)
  return wrap_inlines(
    '#astate-keyterm(rgb("' .. KEY_TERM .. '"), rgb("' .. KEY_TERM_INVERSE .. '"))[',
    content)
end

--------------------------------------------------------------------------
-- Inline handling
--------------------------------------------------------------------------

local function Span(elem)
  local classes = normalise(elem.classes)
  elem.classes = classes
  if not is_typst then
    return elem
  end

  -- A fragment is a Reveal reveal-step, flattened here to its final appearance.
  -- `.fragment.highlight-blue` recolours the *text* when the step is reached;
  -- it is not a background highlight, so it must not be treated as one.  The
  -- SCSS guards the same case with `.highlight-red:not(.fragment)`.
  if has(classes, 'fragment') then
    for name, value in pairs(colors) do
      if has(classes, 'highlight-' .. name) then
        return wrap_inlines('#text(fill: rgb("' .. value .. '"))[', elem.content)
      end
    end
    return elem.content
  end

  if has(classes, 'term') then
    return key_term(elem.content)
  end

  -- `.pseudo` marks a placeholder inside a `.syntax` block.
  if has(classes, 'pseudo') then
    return wrap_inlines(
      '#highlight(fill: rgb("#EAF2FC"), extent: 1pt)[#text(' ..
      'style: "italic", size: 0.9em, fill: rgb("#1A5490"))[', elem.content, ']]')
  end

  local content = elem.content
  local args = text_args(classes)
  if #args > 0 then
    content = wrap_inlines('#text(' .. table.concat(args, ', ') .. ')[', content)
  end

  for name, bg in pairs(highlights) do
    if has(classes, 'highlight-' .. name) then
      return wrap_inlines('#highlight(fill: rgb("' .. bg .. '"))[', content)
    end
  end

  if #args > 0 then
    return content
  end
  return elem
end

-- Raw HTML `<br>` is a hard line break in Reveal; the Typst writer drops raw
-- HTML, so the lines would run together.  Make it a real line break.
local function RawInline(elem)
  if is_typst and elem.format == 'html'
      and elem.text:match('^<%s*[bB][rR]%s*/?%s*>$') then
    return pandoc.LineBreak()
  end
  return nil
end

-- `**_term_**` is a key term; `_**text**_` is plain bold-italic.  Order matters.
local function Strong(elem)
  if not is_typst then
    return nil
  end
  if #elem.content == 1 and elem.content[1].t == 'Emph' then
    return key_term(elem.content[1].content)
  end
  return nil
end

--------------------------------------------------------------------------
-- Block handling
--------------------------------------------------------------------------

-- True for a fragment that has disappeared by the slide's last step.
local function gone_classes(classes)
  return has(classes, 'fragment')
    and (has(classes, 'fade-out') or has(classes, 'fade-in-then-out'))
end

local function hidden_at_end(block)
  if block.t == 'Div' then
    return gone_classes(block.classes)
  end
  if (block.t == 'Para' or block.t == 'Plain') then
    local shown = false
    for _, inline in ipairs(block.content) do
      if inline.t == 'Image' or inline.t == 'Span' then
        if not gone_classes(inline.classes) then shown = true end
      elseif inline.t ~= 'Space' and inline.t ~= 'SoftBreak' then
        shown = true
      end
    end
    return not shown
  end
  return false
end

local function Div(elem)
  local classes = normalise(elem.classes)
  elem.classes = classes

  -- Speaker notes are Reveal-only; they must not leak into the PDF.
  if has(classes, 'notes') then
    return is_typst and {} or elem
  end

  -- Pseudocode: quoted blocks keep one line per source line.
  --
  -- The `.algorithm blockquote { white-space: pre }` rule in the SCSS cannot do
  -- this on its own: quarto runs pandoc with `wrap: none`, so a soft break is
  -- written as a space rather than a newline and there is nothing left in the
  -- HTML for `pre` to preserve. Typst collapses soft breaks to spaces too.
  -- Promoting them to hard breaks fixes both formats the same way.
  if has(classes, 'algorithm') then
    local content = elem.content:walk({
      BlockQuote = function(quoted)
        local kept = pandoc.BlockQuote(quoted.content):walk({
          SoftBreak = function() return pandoc.LineBreak() end,
        })
        if not is_typst then
          return kept
        end
        return wrap_blocks(
          '#block(above: 0.6em, below: 0.4em)[' ..
          '#text(font: "DejaVu Sans Mono", size: 0.9em)[', kept.content, ']]')
      end,
    })
    if not is_typst then
      elem.content = content
      return elem
    end
    return wrap_blocks(
      '#block(width: 100%, stroke: (left: 2pt + rgb("' .. colors.blue ..
      '")), inset: (left: 0.5em, y: 0.2em), radius: 1pt)[', content)
  end

  -- In RevealJS, Quarto's built-in filter turns `::: {.aside}` into a
  -- bottom-of-slide `<aside>` element before our CSS can style it.
  -- Rename it to `.astate-aside` pre-quarto so it renders as the
  -- contract's grey italic inline box while leaving Quarto's numbered
  -- `<aside><ol class="aside-footnotes">` untouched.
  if not is_typst and has(classes, 'aside') then
    for i, c in ipairs(classes) do
      if c == 'aside' then
        classes[i] = 'astate-aside'
      end
    end
    elem.classes = classes
  end

  if not is_typst then
    return elem
  end

  -- The stretched image and the rest of its slide (see LayoutSlides).
  if has(classes, 'astate-stretch') then
    return wrap_blocks('#astate-stretch[', elem.content)
  end
  if has(classes, 'astate-fit') then
    return wrap_blocks('#astate-fit[', elem.content)
  end
  if has(classes, 'astate-pinned') then
    return wrap_blocks('#astate-pinned[', elem.content)
  end

  -- `.r-stack` piles its children on one spot and fragments swap them, so a
  -- PDF laying them out one after another overflowed the slide.  Show the
  -- final state, as fragments do elsewhere: the layers still visible after
  -- the last step, overlaid.
  if has(classes, 'r-stack') then
    local layers = pandoc.List()
    for _, child in ipairs(elem.content) do
      if not hidden_at_end(child) then
        layers:insert(child)
      end
    end
    if #layers == 0 then
      return {}
    end
    local out = pandoc.List({ pandoc.RawBlock('typst', '#block(width: 100%)[') })
    out:insert(layers[1])
    for i = 2, #layers do
      out:extend(wrap_blocks('#place(top + center)[', { layers[i] }))
    end
    out:insert(pandoc.RawBlock('typst', ']'))
    return out
  end

  -- A tinted semantic block, optionally also carrying text properties.
  for name, fill in pairs(block_fills) do
    if has(classes, name) then
      local inner = elem.content
      local args = text_args(classes)
      if #args > 0 then
        inner = wrap_blocks('#text(' .. table.concat(args, ', ') .. ')[', inner)
      end
      return wrap_blocks(
        '#block(width: 100%, fill: rgb("' .. fill .. '"), inset: 0.6em, ' ..
        'radius: 2pt, above: 0.35em, below: 0.35em)[', inner)
    end
  end

  -- A small muted note anchored to the bottom of the slide.
  if has(classes, 'aside-small') then
    return wrap_blocks(
      '#place(bottom + left, block(width: 100%)[' ..
      '#text(size: 0.575em, fill: rgb("' .. TEXT_MUTED .. '"))[', elem.content,
      ']])')
  end

  -- Vertically centre the block on the slide.
  if has(classes, 'vertical-center') or has(classes, 'middle') then
    local inner = elem.content
    if has(classes, 'middle') then
      inner = wrap_blocks('#align(center)[', inner)
    end
    local out = pandoc.List({ pandoc.RawBlock('typst', '#v(1fr)') })
    out:extend(inner)
    out:insert(pandoc.RawBlock('typst', '#v(1fr)'))
    return out
  end

  -- A table with no rules at all.
  if has(classes, 'nolines') then
    return wrap_blocks('#[#set table(stroke: none);', elem.content)
  end

  -- Grammar/syntax specification: italic, in the code font.
  if has(classes, 'syntax') then
    return wrap_blocks(
      '#block(above: 0.5em, below: 0.5em)[#set par(leading: 0.4em, spacing: 0.4em);' ..
      '#text(font: "DejaVu Sans Mono", style: "italic", fill: rgb("#1A5490"))[',
      elem.content, ']]')
  end

  local args = text_args(classes)
  if #args > 0 then
    -- A `.columns` container keeps its div (wrapped whole) so that
    -- columns.lua, which runs later, can still find it and build the grid;
    -- a `.column` keeps its div so the parent `.columns` can find it.
    if has(classes, 'columns') then
      return wrap_blocks('#text(' .. table.concat(args, ', ') .. ')[', { elem })
    end
    local wrapped = wrap_blocks('#text(' .. table.concat(args, ', ') .. ')[', elem.content)
    if has(classes, 'column') then
      elem.content = wrapped
      return elem
    end
    return wrapped
  end

  if has(classes, 'aside') then
    return wrap_blocks(
      '#block(fill: luma(240), inset: 0.8em, radius: 3pt, ' ..
      'stroke: (left: 2pt + luma(180)))[#text(size: 0.9em, style: "italic")[',
      elem.content, ']]')
  end

  if has(classes, 'footnotes') then
    return wrap_blocks('#slide-note[', elem.content)
  end

  return elem
end

-- Definition-list terms are key terms.  Definitions keep their block structure,
-- so a definition may contain lists, code blocks or several paragraphs.
--
-- Each item is emitted as two self-contained `#block(...)[...]` calls rather
-- than as items of one `#terms(...)` call: pandoc separates blocks with blank
-- lines, which closes Typst's code mode, so a call whose argument list spans
-- several pandoc blocks leaks its own source as literal text after the first
-- item.  A hanging indent gives the same shape as a term list.
local function DefinitionList(elem)
  if not is_typst then
    return nil
  end
  local out = pandoc.List()
  for _, item in ipairs(elem.content) do
    local term, definitions = item[1], item[2]
    out:insert(pandoc.RawBlock('typst', '#block(above: 0.65em, below: 0.25em)['))
    out:insert(pandoc.Plain(key_term(term)))
    out:insert(pandoc.RawBlock('typst', ']'))
    for _, definition in ipairs(definitions) do
      out:extend(wrap_blocks('#block(inset: (left: 1.5em))[', definition))
    end
  end
  return out
end

-- `. . .` is Reveal's pause marker.  Pandoc reads it as a paragraph of three
-- dots, which would otherwise print literally in the PDF.
--
-- A paragraph holding only `\` (a hard line break) is the decks' blank-line
-- spacer.  In Reveal it is an empty line, one full line box high; Typst lays
-- an empty line out at roughly a cap height, so the gap came out ~13pt short.
-- Emit a block one line pitch tall (minus the cap height a text line counts).
local function Para(elem)
  if not is_typst then
    return nil
  end
  if pandoc.utils.stringify(elem.content) == '. . .' then
    return {}
  end
  local only_breaks = #elem.content > 0
  for _, inline in ipairs(elem.content) do
    if inline.t ~= 'LineBreak' and inline.t ~= 'SoftBreak' and inline.t ~= 'Space' then
      only_breaks = false
      break
    end
  end
  if only_breaks then
    return pandoc.RawBlock('typst', '#block(height: 1.36em)[]')
  end
  return nil
end

-- Paired half-width columns.  These are written as two sibling divs, so they
-- have to be merged at the block-list level rather than one Div at a time.
-- Reveal floats them with CSS; Typst needs an explicit grid.
local column_pairs = {
  ['pull-left']        = { 'pull-right',  '47%', '47%' },
  ['left-column']      = { 'right-column', '49%', '49%' },
  ['left-column-grey'] = { 'right-column', '49%', '49%' },
}

local function leading_column(classes)
  for name, spec in pairs(column_pairs) do
    if has(classes, name) then
      return name, spec
    end
  end
  return nil, nil
end

local function Blocks(blocks)
  if not is_typst then
    return nil
  end
  local out = pandoc.List()
  local i = 1
  while i <= #blocks do
    local block, following = blocks[i], blocks[i + 1]
    local merged = false
    if block.t == 'Div' then
      local name, spec = leading_column(normalise(block.classes))
      if spec and following ~= nil and following.t == 'Div'
          and has(normalise(following.classes), spec[1]) then
        local left = block.content
        if name == 'left-column-grey' then
          left = wrap_blocks(
            '#text(fill: rgb("' .. colors.grey .. '"))[', left)
        end
        out:insert(pandoc.RawBlock('typst', string.format(
          '#grid(columns: (%s, %s), gutter: 1em, [', spec[2], spec[3])))
        out:extend(left)
        out:insert(pandoc.RawBlock('typst', '], ['))
        out:extend(following.content)
        out:insert(pandoc.RawBlock('typst', '])'))
        i = i + 2
        merged = true
      end
    end
    if not merged then
      out:insert(block)
      i = i + 1
    end
  end
  return out
end

-- `code-line-numbers="3-4"` / `"1,3-5"` / `"1-2|3-4"`.
--
-- Reveal walks the `|`-separated groups as reveal steps; a PDF has no steps, so
-- the union of every group is highlighted at once.  That shows more than
-- Reveal's final step does, which is the useful reading for printed notes.
local function parse_line_numbers(spec)
  local lines = {}
  for part in spec:gmatch('[^|,]+') do
    part = part:match('^%s*(.-)%s*$')
    local from, to = part:match('^(%d+)%s*-%s*(%d+)$')
    if from then
      for n = tonumber(from), tonumber(to) do
        lines[#lines + 1] = n
      end
    elseif part:match('^%d+$') then
      lines[#lines + 1] = tonumber(part)
    end
  end
  return lines
end

local function CodeBlock(elem)
  if not is_typst then
    return nil
  end
  local spec = elem.attributes['code-line-numbers']
  if spec == nil then
    return nil
  end
  local lines = parse_line_numbers(spec)
  if #lines == 0 then
    return nil
  end
  -- A single-element Typst array needs the trailing comma.
  local list = '(' .. table.concat(lines, ', ') .. (#lines == 1 and ',)' or ')')
  return {
    pandoc.RawBlock('typst', '#astate-code-highlight(' .. list .. ')['),
    elem,
    pandoc.RawBlock('typst', ']'),
  }
end

-- `.inverse` dark slide: `## Title {.inverse}` or `# Section {.inverse}`.
--
-- Reveal: the class alone only darkened the section's content box, leaving the
-- bar gap, the footer and hanging bullets on white.  Reveal's own
-- `background-color` slide attribute paints the whole slide instead.
--
-- Typst: the writer drops heading classes, and a div cannot repaint the page.
-- The slide's body is wrapped in `astate-inverse-slide`, which drops a marker
-- that the page background looks for on its own page.  The body runs to the
-- next slide boundary; a `---` continuation is a new slide and is not dark,
-- matching Reveal, where it is a separate section without the class.
local INVERSE_BG = '#272822'

local function is_inverse(block)
  return block.t == 'Header' and block.level <= 2
    and has(block.classes, 'inverse')
end

local function starts_slide(block)
  return (block.t == 'Header' and block.level <= 2)
    or block.t == 'HorizontalRule'
end

-- The start of a step page (see expand_steps).
local function is_step_slide(block)
  return block.t == 'RawBlock' and block.text:match('^#astate%-step%-slide%(') ~= nil
end

local function Header(elem)
  if is_typst or not is_inverse(elem) then
    return nil
  end
  elem.attributes['background-color'] = INVERSE_BG
  return elem
end

local function Pandoc(doc)
  if not is_typst then
    return nil
  end
  -- Drop HorizontalRule separators immediately before a slide heading (# or ##),
  -- another separator, or end-of-document so Typst does not emit a blank page.
  local filtered = pandoc.List()
  for idx, block in ipairs(doc.blocks) do
    local next_block = doc.blocks[idx + 1]
    if not (block.t == 'HorizontalRule' and (
      next_block == nil
      or (next_block.t == 'Header' and next_block.level <= 2)
      or next_block.t == 'HorizontalRule'
    )) then
      filtered:insert(block)
    end
  end
  local blocks, out, i = filtered, pandoc.List(), 1
  while i <= #blocks do
    local block = blocks[i]
    out:insert(block)
    i = i + 1
    if is_inverse(block) then
      -- Each step page of a stepped slide (`pdf-fragments: steps`) is dark
      -- too, so each gets its own wrapper and marker.
      repeat
        local body = pandoc.List()
        while i <= #blocks and not starts_slide(blocks[i])
            and not is_step_slide(blocks[i]) do
          body:insert(blocks[i])
          i = i + 1
        end
        out:extend(wrap_blocks('#astate-inverse-slide[', body))
        local more = i <= #blocks and is_step_slide(blocks[i])
        if more then
          out:insert(blocks[i])
          i = i + 1
        end
      until not more
    end
  end
  doc.blocks = out
  return doc
end

--------------------------------------------------------------------------
-- Per-slide layout for Typst (runs as a first pass, before any div is
-- turned into raw Typst)
--------------------------------------------------------------------------

local function starts_any_slide(block)
  return (block.t == 'Header' and block.level <= 2)
    or block.t == 'HorizontalRule'
end

-- Blocks that float at the bottom of the slide: notes, and blocks a deck
-- pins there (the class `astate-pinned` is the hook for that).
local function is_float(block)
  return block.t == 'Div' and (has(normalise(block.classes), 'footnotes')
    or has(block.classes, 'astate-pinned'))
end

-- The image, if `block` is a paragraph holding nothing but one image, or a
-- figure holding nothing but such a paragraph (Quarto's `div.quarto-figure`
-- in Reveal, which it stretches too, caption and all).
local function lone_image(block)
  if (block.t == 'Para' or block.t == 'Plain') and #block.content == 1
      and block.content[1].t == 'Image' then
    return block.content[1]
  end
  if block.t == 'Figure' and #block.content == 1 then
    return lone_image(block.content[1])
  end
  return nil
end

-- Quarto's applyStretch (src/format/reveal/format-reveal.ts) gives a slide's
-- image Reveal's `r-stretch` when the slide has exactly one image, the slide
-- and image are not `.nostretch`, the image has no height, is not
-- `.absolute`, is not inside a column/fragment/layout panel, the slide has no
-- footnote aside, and the image is alone in a top-level paragraph or figure.
-- The same rules here; only those top-level cases are handled, which also
-- rules out the column/fragment/panel ancestors.
local function stretch_image(header, body)
  if header and has(header.classes or {}, 'nostretch') then
    return nil
  end
  local images, notes = 0, false
  pandoc.Blocks(body):walk({
    Image = function() images = images + 1 end,
    Note = function() notes = true end,
  })
  if images ~= 1 or notes then
    return nil
  end
  for i, block in ipairs(body) do
    local img = lone_image(block)
    if img then
      if has(img.classes, 'nostretch') or has(img.classes, 'absolute')
          or img.attributes['height'] then
        return nil
      end
      return i
    end
  end
  return nil
end

local function layout_slide(header, body, auto_stretch)
  -- Floats first: a float only reserves room below content that follows it.
  local notes, rest = pandoc.List(), pandoc.List()
  for _, block in ipairs(body) do
    if is_float(block) then notes:insert(block) else rest:insert(block) end
  end

  local at = auto_stretch and stretch_image(header, rest) or nil
  if at then
    local img = lone_image(rest[at])
    img.classes:insert('astate-stretch-img')
    local before, tail = pandoc.List(), pandoc.List()
    for i, block in ipairs(rest) do
      if i < at then before:insert(block) else tail:insert(block) end
    end
    before:insert(pandoc.Div(tail, pandoc.Attr('', { 'astate-stretch' })))
    rest = before
  elseif #rest > 0 and (header == nil or header.level == 2) then
    -- A stretched slide fits by construction; a `#` divider is laid out by
    -- its heading rule.  Anything else may need shrinking to fit.
    rest = pandoc.List({ pandoc.Div(rest, pandoc.Attr('', { 'astate-fit' })) })
  end

  -- Text classes on the slide's heading (`## Title {.small-70}`) style the
  -- whole slide in Reveal, where they land on the slide's <section>.
  local args = header and text_args(normalise(header.classes)) or {}
  if #args > 0 then
    local open = '#text(' .. table.concat(args, ', ') .. ')['
    rest = wrap_blocks(open, rest)
    local styled_notes = pandoc.List()
    for _, n in ipairs(notes) do styled_notes:extend(wrap_blocks(open, { n })) end
    notes = styled_notes
  end

  local out = pandoc.List()
  out:extend(notes)
  out:extend(rest)
  return out
end

--------------------------------------------------------------------------
-- Fragment steps (Typst, `pdf-fragments: steps`)
--
-- By default a PDF shows each slide as it looks after its last reveal step
-- (see Span and the `.r-stack` case in Div).  With `pdf-fragments: steps` a
-- slide with fragments becomes one page per step instead, as Reveal shows it:
-- page 0 with no fragment shown, then one page per step.
--
-- Every page lays out the whole slide; a fragment not shown at a step is
-- wrapped in `#hide`, which keeps its space just as Reveal's
-- `visibility: hidden` does, so nothing moves from page to page and
-- `astate-fit` picks the same scale on each.
--
-- Pages after the first open with `#astate-step-slide()` rather than a copy
-- of the heading: the heading would add a second outline entry and a second
-- copy of its label.  The template repaints the title bar from its slide-title
-- state, leaves a marker that keeps the slide number from advancing, and
-- restores the figure/footnote/equation counters saved on the first page.
-- Identifiers are kept on the first page only, so each label occurs once.
--------------------------------------------------------------------------

local FRAG_SEQ = 'astate-frag-seq'

-- Classes that only describe the fragment's animation.  `highlight-*` and
-- `highlight-current-*` are handled separately, as they become text colours.
local fragment_styles = {
  'fragment', 'fade-in', 'fade-out', 'fade-up', 'fade-down', 'fade-left',
  'fade-right', 'fade-in-then-out', 'fade-in-then-semi-out', 'current-visible',
  'semi-fade-out', 'grow', 'shrink', 'strike', 'custom',
}

local function steps_enabled(meta)
  local v = meta['pdf-fragments']
  return v ~= nil and pandoc.utils.stringify(v) == 'steps'
end

-- How a fragment behaves across steps: which steps it is shown at, relative
-- to its own step `s`, and any style it gains.
local function fragment_rule(classes)
  for name in pairs(colors) do
    if has(classes, 'highlight-current-' .. name) then
      return { shown = 'always', color = name, when = 'at' }
    end
  end
  for name in pairs(colors) do
    if has(classes, 'highlight-' .. name) then
      return { shown = 'always', color = name, when = 'from' }
    end
  end
  if has(classes, 'fade-out') then
    return { shown = 'before' }
  end
  if has(classes, 'fade-in-then-out') or has(classes, 'current-visible') then
    return { shown = 'at' }
  end
  -- Effects on a fragment visible throughout, as Reveal's CSS gives them.
  -- `grow` and `shrink` are CSS transforms, which do nothing to an inline
  -- span in Reveal, so here too they only scale blocks.
  if has(classes, 'strike') then
    return { shown = 'always', effect = '#strike[', when = 'from' }
  end
  if has(classes, 'semi-fade-out') then
    return { shown = 'always', effect = '#astate-semi-fade[', when = 'from' }
  end
  if has(classes, 'grow') then
    return { shown = 'always', effect = '#scale(130%)[', when = 'from',
      block_only = true }
  end
  if has(classes, 'shrink') then
    return { shown = 'always', effect = '#scale(70%)[', when = 'from',
      block_only = true }
  end
  if has(classes, 'fade-in-then-semi-out') then
    return { shown = 'from', effect = '#astate-semi-fade[', when = 'after' }
  end
  return { shown = 'from' }  -- fade-in and every other entrance
end

local function at_step(when, k, s)
  if when == 'always' then return true end
  if when == 'from' then return k >= s end
  if when == 'before' then return k < s end
  if when == 'at' then return k == s end
  if when == 'after' then return k > s end
  return true
end

-- An incremental list item, wrapped (temporarily) in a fragment div of this
-- class so that it is numbered and stepped like any other fragment.
local LIST_ITEM = 'astate-step-item'

local enum_styles = {
  Decimal = '1', DefaultStyle = '1', Example = '1',
  LowerAlpha = 'a', UpperAlpha = 'A', LowerRoman = 'i', UpperRoman = 'I',
}

-- The Typst numbering pattern for an ordered list's attributes.
local function enum_numbering(attrs)
  local n = enum_styles[attrs.style] or '1'
  if attrs.delimiter == 'OneParen' then return n .. ')' end
  if attrs.delimiter == 'TwoParens' then return '(' .. n .. ')' end
  return n .. '.'
end

-- Make the items of incremental lists fragments, as Pandoc does for Reveal:
-- every list when `incremental: true`, and every list inside an
-- `.incremental` div, but none inside a `.nonincremental` one.  Nested
-- lists follow the same setting, and their items are steps of their own.
-- Each such list is wrapped in `astate-step-list` (see the template), which
-- hides the marker of an item not yet shown.
local function mark_incremental(blocks, on)
  local out = pandoc.List()
  for _, b in ipairs(blocks) do
    if b.t == 'Div' then
      local inner = on
      if has(b.classes, 'incremental') then
        inner = true
      elseif has(b.classes, 'nonincremental') then
        inner = false
      end
      b.content = mark_incremental(b.content, inner)
      out:insert(b)
    elseif b.t == 'BlockQuote' then
      b.content = mark_incremental(b.content, on)
      out:insert(b)
    elseif b.t == 'BulletList' or b.t == 'OrderedList' then
      b.content = b.content:map(function(item)
        item = mark_incremental(item, on)
        if on then
          return { pandoc.Div(item, pandoc.Attr('', { 'fragment', LIST_ITEM })) }
        end
        return item
      end)
      if on then
        local open = '#astate-step-list['
        if b.t == 'OrderedList' then
          open = string.format('#astate-step-list(numbering: "%s", start: %d)[',
            enum_numbering(b.listAttributes), b.listAttributes.start)
          b.listAttributes = pandoc.ListAttributes(1, 'DefaultStyle', 'DefaultDelim')
        end
        out:extend(wrap_blocks(open, { b }))
      else
        out:insert(b)
      end
    else
      out:insert(b)
    end
  end
  return out
end

-- A list item's blocks at a step where it is not yet shown.  Nested lists are
-- left alone: their items are later steps and hide themselves.  The first
-- hidden block carries the <astate-li-hidden> mark that hides the marker.
local function hidden_item(blocks)
  local out, mark = pandoc.List(), '#metadata(none)<astate-li-hidden>'
  for _, b in ipairs(blocks) do
    if b.t == 'BulletList' or b.t == 'OrderedList' or b.t == 'RawBlock' then
      if mark ~= '' then
        out:insert(pandoc.RawBlock('typst', '#hide[' .. mark .. ']'))
        mark = ''
      end
      out:insert(b)
    elseif b.t == 'Plain' or b.t == 'Para' then
      b.content:insert(1, pandoc.RawInline('typst', '#hide[' .. mark))
      b.content:insert(pandoc.RawInline('typst', ']'))
      mark = ''
      out:insert(b)
    else
      out:extend(wrap_blocks('#hide[' .. mark, { b }))
      mark = ''
    end
  end
  return out
end

-- `. . .` pauses (top level of the slide, as in Pandoc's Reveal writer): the
-- blocks after each pause become one fragment.  Floats (notes, pinned blocks)
-- stay outside, where the slide layout looks for them.
local function is_pause(block)
  return block.t == 'Para' and pandoc.utils.stringify(block.content) == '. . .'
end

local FRAG_GROUP = 'astate-frag-group'
local pause_groups = 0

-- Pandoc splits pauses in any block list, so this recurses into divs
-- (columns, styled blocks).  `top` marks the slide's own block list, whose
-- floats the slide layout lifts out: a float after a pause stays a float but
-- joins its segment's step (they share an `astate-frag-group`).
local function pauses_to_fragments(body, top)
  local out, segment, floats, paused = pandoc.List(), pandoc.List(), pandoc.List(), false
  local function close()
    if paused and (#segment > 0 or #floats > 0) then
      pause_groups = pause_groups + 1
      local group = tostring(pause_groups)
      if #segment > 0 then
        out:insert(pandoc.Div(segment,
          pandoc.Attr('', { 'fragment' }, { [FRAG_GROUP] = group })))
      end
      for _, f in ipairs(floats) do
        f.classes:insert('fragment')
        f.attributes[FRAG_GROUP] = group
        out:insert(f)
      end
    else
      out:extend(segment)
      out:extend(floats)
    end
    segment, floats = pandoc.List(), pandoc.List()
  end
  for _, block in ipairs(body) do
    if is_pause(block) then
      close()
      paused = true
    else
      if block.t == 'Div' then
        block.content = pauses_to_fragments(block.content, false)
      end
      if top and is_float(block) then
        floats:insert(block)
      else
        segment:insert(block)
      end
    end
  end
  close()
  return out
end

-- Stepped line highlighting, `code-line-numbers="1-2|3-4"`.  Reveal (via
-- Quarto's line-highlight plugin) shows the block with the first group
-- highlighted and appends a clone per later group as a fragment, each its
-- own step unless the block has a `fragment-index`, in which case the clones
-- take that index and the ones after it.  Here the block becomes a
-- container of those copies; each step page keeps only the latest one shown,
-- so the code stays in place and only the highlight moves.
local CODE_STEPS = 'astate-code-steps'
local CODE_STEP = 'astate-code-step'
local CODE_ORD = 'astate-code-ord'
local SHOWN = 'astate-shown'

local function highlight_groups(spec)
  local groups = {}
  for group in (spec .. '|'):gmatch('([^|]*)|') do
    groups[#groups + 1] = group
  end
  return groups
end

-- Number the slide's code blocks (for codefocus's `data-code-block`) and
-- split those with stepped highlighting.
local function split_code_steps(blocks)
  local ord = 0
  return pandoc.Blocks(blocks):walk({
    CodeBlock = function(cb)
      ord = ord + 1
      cb.attributes[CODE_ORD] = tostring(ord)
      local spec = cb.attributes['code-line-numbers']
      if spec == nil or not spec:find('|', 1, true) then
        return cb
      end
      local groups = highlight_groups(spec)
      local index = tonumber(cb.attributes['fragment-index']
        or cb.attributes['data-fragment-index'] or '')
      cb.attributes['fragment-index'] = nil
      cb.attributes['data-fragment-index'] = nil
      -- A code block that is itself a fragment: the container carries that.
      local outer = pandoc.List({ CODE_STEPS })
      if has(cb.classes, 'fragment') then
        cb.classes = cb.classes:filter(function(c)
          if c == 'fragment' or has(fragment_styles, c) then
            outer:insert(c)
            return false
          end
          return true
        end)
      end
      local copies = pandoc.List()
      for i, group in ipairs(groups) do
        local copy = cb:clone()
        copy.attributes['code-line-numbers'] = group
        if i == 1 then
          copies:insert(copy)
        else
          local attrs = {}
          if index then
            attrs['fragment-index'] = tostring(index + i - 2)
          end
          copies:insert(pandoc.Div({ copy },
            pandoc.Attr('', { 'fragment', CODE_STEP }, attrs)))
        end
      end
      local container = pandoc.Div(copies, pandoc.Attr('', outer))
      if index and has(outer, 'fragment') then
        container.attributes['fragment-index'] = tostring(index)
      end
      return container
    end,
  })
end

-- codefocus: a fragment with `data-code-focus="1-3"` highlights those lines
-- of the slide's `data-code-block`-th code block (default the first) while it
-- is the current step, replacing any other highlight.
local function code_focus_at(blocks, step_of, k)
  local focus = {}
  local function scan(el)
    if el.attr then
      local seq = tonumber(el.attributes[FRAG_SEQ] or '')
      local lines = el.attributes['data-code-focus'] or el.attributes['code-focus']
      if seq and lines and step_of[seq] == k then
        local n = tonumber(el.attributes['data-code-block']
          or el.attributes['code-block'] or '1') or 1
        focus[n] = lines
      end
    end
    return nil
  end
  pandoc.Blocks(blocks):walk({ traverse = 'topdown', Block = scan, Inline = scan })
  return focus
end

-- Quarto keeps some elements (figures, tables and callouts with a
-- caption or id) as custom nodes: a placeholder div whose identifier,
-- classes and attributes live in a side table keyed by the div's
-- `__quarto_custom_id`.  A cloned placeholder still points at the same entry.
local function custom_data(el)
  if el.t ~= 'Div' or el.attributes.__quarto_custom ~= 'true' then
    return nil
  end
  local ast = quarto._quarto and quarto._quarto.ast
  return ast and ast.custom_node_data[el.attributes.__quarto_custom_id]
end

-- Give a cloned placeholder its own side-table entry, so its classes can be
-- changed per step, and rename its identifier unless it keeps it.
local function fork_custom(el, data, suffix, keep_id)
  local copy = setmetatable({}, getmetatable(data))
  for key, value in pairs(data) do
    if (key == 'classes' or key == 'attributes') and value.clone then
      value = value:clone()
    end
    rawset(copy, key, value)
  end
  rawset(copy, '__quarto_custom_node', el)
  if not keep_id and copy.identifier and copy.identifier ~= '' then
    -- Renamed, not removed: an unlabelled float would lose its number.
    rawset(copy, 'identifier', copy.identifier .. '-astate-step-' .. suffix)
  end
  local id = el.attributes.__quarto_custom_id .. '-astate-step-' .. suffix
  quarto._quarto.ast.custom_node_data[id] = copy
  el.attributes.__quarto_custom_id = id
  return copy
end

-- Tag each fragment with its document-order number and work out its step,
-- as Reveal's sortFragments does: fragments with a `fragment-index` come
-- first, grouped by index in ascending order (gaps closed up), then every
-- fragment without one, each its own step, in document order.
local function number_fragments(blocks)
  local seq, explicit, group_seq = 0, {}, {}
  local function mark(el)
    if not el.attr then
      return nil
    end
    local attr = custom_data(el) or el
    if has(attr.classes or {}, 'fragment') then
      local group = el.attributes[FRAG_GROUP]
      el.attributes[FRAG_GROUP] = nil
      if group and group_seq[group] then
        el.attributes[FRAG_SEQ] = tostring(group_seq[group])
        return el
      end
      seq = seq + 1
      if group then group_seq[group] = seq end
      el.attributes[FRAG_SEQ] = tostring(seq)
      explicit[seq] = tonumber(attr.attributes['fragment-index']
        or attr.attributes['data-fragment-index'] or '')
      return el
    end
    return nil
  end
  blocks = pandoc.Blocks(blocks):walk({
    traverse = 'topdown', Block = mark, Inline = mark })

  local indices, seen = {}, {}
  for i = 1, seq do
    local idx = explicit[i]
    if idx and not seen[idx] then
      seen[idx] = true
      indices[#indices + 1] = idx
    end
  end
  table.sort(indices)
  local rank = {}
  for r, idx in ipairs(indices) do rank[idx] = r end

  local step_of, steps = {}, #indices
  for i = 1, seq do
    if explicit[i] then
      step_of[i] = rank[explicit[i]]
    else
      steps = steps + 1
      step_of[i] = steps
    end
  end
  return blocks, step_of, steps
end

-- Divs whose structure a later pass looks for (`.column` inside `.columns`,
-- and the paired half-width columns) keep their div and hide its contents.
local function keeps_div(classes)
  return has(classes, 'column') or leading_column(classes) ~= nil
    or has(classes, 'pull-right') or has(classes, 'right-column')
end

-- The slide's blocks as they stand at step `k`.  Identifiers are kept only
-- when `keep_ids` is set (the slide's first page), so each label occurs once.
local function blocks_at_step(blocks, step_of, k, keep_ids)
  local focus = code_focus_at(blocks, step_of, k)
  local function apply(el, is_block)
    if not el.attr then
      return nil
    end
    if el.t == 'CodeBlock' then
      local ord = tonumber(el.attributes[CODE_ORD] or '')
      el.attributes[CODE_ORD] = nil
      if ord and focus[ord] then
        el.attributes['code-line-numbers'] = focus[ord]
      end
    end
    -- Stepped highlighting: keep the latest copy shown (its fragment wrapper
    -- has been visited already and marked).
    local chosen
    if el.t == 'Div' and has(el.classes, CODE_STEPS) then
      chosen = el.content[1]
      for i = 2, #el.content do
        local c = el.content[i]
        if c.t == 'Div' and c.attributes[SHOWN] == '1' then
          chosen = c.content[1]
        end
      end
    end
    local attr = el
    local data = custom_data(el)
    if data then
      attr = fork_custom(el, data, tostring(k), keep_ids)
    elseif not keep_ids then
      el.identifier = ''
    end
    local seq = tonumber(el.attributes[FRAG_SEQ] or '')
    if not seq then
      return chosen or el
    end
    local s = step_of[seq]
    el.attributes[FRAG_SEQ] = nil
    attr.attributes['fragment-index'] = nil
    attr.attributes['data-fragment-index'] = nil

    local classes = normalise(attr.classes)
    local rule = fragment_rule(classes)
    local kept = pandoc.List()
    for _, c in ipairs(classes) do
      local animation = c:match('^highlight%-') or has(fragment_styles, c)
      if not animation then kept:insert(c) end
    end
    -- A highlight fragment recolours the text (see Span); `.red` etc. are
    -- the text colours, so the span or div is then styled like any other.
    if rule.color and at_step(rule.when, k, s) then
      kept:insert(1, rule.color)
    end
    attr.classes = kept

    if el.t == 'Div' and has(classes, CODE_STEP) then
      el.attributes[SHOWN] = at_step(rule.shown, k, s) and '1' or '0'
      return el
    end
    if chosen then
      if at_step(rule.shown, k, s) then
        return chosen
      end
      return wrap_blocks('#hide[', { chosen })
    end
    if el.t == 'Div' and has(classes, LIST_ITEM) then
      if at_step(rule.shown, k, s) then
        return el.content
      end
      return hidden_item(el.content)
    end

    local open
    if not at_step(rule.shown, k, s) then
      open = '#hide['
    elseif rule.effect and at_step(rule.when, k, s)
        and (is_block or not rule.block_only) then
      open = rule.effect
    end
    if not open then
      return el
    end
    if not is_block then
      return wrap_inlines(open, { el })
    end
    if el.t == 'Div' and not data and keeps_div(kept) then
      el.content = wrap_blocks(open, el.content)
      return el
    end
    return wrap_blocks(open, { el })
  end
  return pandoc.Blocks(blocks):walk({
    Block = function(el) return apply(el, true) end,
    Inline = function(el) return apply(el, false) end,
  })
end

-- One copy of the slide's laid-out body per step, or the body unchanged when
-- it has no fragments.
local function expand_steps(numbered, step_of, steps)
  local notes = 0
  pandoc.Blocks(numbered):walk({ Note = function() notes = notes + 1 end })
  local step_slide = notes > 0
    and string.format('#astate-step-slide(notes: %d)', notes)
    or '#astate-step-slide()'
  local out = pandoc.List({ pandoc.RawBlock('typst', '#astate-step-save()') })
  for k = 0, steps do
    if k > 0 then
      out:insert(pandoc.RawBlock('typst', step_slide))
    end
    local copy = numbered:map(function(b) return b:clone() end)
    out:extend(blocks_at_step(copy, step_of, k, k == 0))
  end
  return out
end

local function LayoutSlides(doc)
  if not is_typst then
    return nil
  end
  local auto_stretch = doc.meta['auto-stretch'] ~= false
  local stepped = steps_enabled(doc.meta)
  -- Quarto passes `incremental: true` to pandoc as a writer option, not as
  -- metadata.
  local incremental = (PANDOC_WRITER_OPTIONS and PANDOC_WRITER_OPTIONS.incremental)
    or doc.meta['incremental'] == true
  local out, header, body, started = pandoc.List(), nil, pandoc.List(), false
  local function flush()
    if started then
      -- A `#` section divider is laid out by its heading rule, which a step
      -- page cannot repeat; `.no-steps` opts a slide out.
      local steps_here = stepped and not (header and (header.level == 1
          or has(header.classes, 'no-steps')))
      -- Fragments are numbered in source order before the layout moves
      -- floats (notes, pinned blocks) to the front.
      local step_of, steps = nil, 0
      if steps_here then
        local numbered
        numbered, step_of, steps = number_fragments(mark_incremental(
          split_code_steps(pauses_to_fragments(body, true)), incremental))
        if steps > 0 then
          body = numbered
        end
      end
      local laid = layout_slide(header, body, auto_stretch)
      if steps > 0 then
        laid = expand_steps(laid, step_of, steps)
      end
      out:extend(laid)
    else
      out:extend(body)  -- before the first slide: title-slide material
    end
    body = pandoc.List()
  end
  for _, block in ipairs(doc.blocks) do
    if starts_any_slide(block) then
      flush()
      started = true
      out:insert(block)
      header = block.t == 'Header' and block or nil
    else
      body:insert(block)
    end
  end
  flush()
  doc.blocks = out
  return doc
end

-- Reveal (citeproc with the IEEE style) prints an in-text `@key` as "[1]";
-- Typst's prose form spells out the authors.  Use the plain form to match.
local function Cite(elem)
  if not is_typst then
    return nil
  end
  for _, c in ipairs(elem.citations) do
    if c.mode == 'AuthorInText' then
      c.mode = 'NormalCitation'
    end
  end
  return elem
end

-- `code-scale: N` in the deck's metadata enlarges code blocks by N (the
-- Typst template reads the same option).
local function CodeScale(meta)
  if is_typst or meta['code-scale'] == nil then
    return nil
  end
  local scale = tonumber(pandoc.utils.stringify(meta['code-scale']))
  if scale and scale ~= 1 then
    quarto.doc.include_text('in-header', string.format(
      '<style>.reveal div.sourceCode code.sourceCode > * { font-size: %gem; }</style>',
      scale))
  end
  return nil
end

return {
  { Meta = CodeScale },
  { Pandoc = LayoutSlides },
  {
    Cite = Cite,
    Pandoc = Pandoc,
    Header = Header,
    CodeBlock = CodeBlock,
    Blocks = Blocks,
    Para = Para,
    Span = Span,
    RawInline = RawInline,
    Strong = Strong,
    Div = Div,
    DefinitionList = DefinitionList,
  }
}
