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
local function Para(elem)
  if is_typst and pandoc.utils.stringify(elem.content) == '. . .' then
    return {}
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
      local body = pandoc.List()
      while i <= #blocks and not starts_slide(blocks[i]) do
        body:insert(blocks[i])
        i = i + 1
      end
      out:extend(wrap_blocks('#astate-inverse-slide[', body))
    end
  end
  doc.blocks = out
  return doc
end

return {
  {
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
