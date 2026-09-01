--[[
Shared class vocabulary for the A-State slide formats.

This file is byte-identical in astate-codeslides and astate-cs-pdf-slides, and
implements the vocabulary specified in STYLE-CONTRACT.md.  For typst it emits
raw Typst; for revealjs the SCSS theme does the styling, so the filter only
normalises class aliases so both sides see one spelling.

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

-- Tokens, per STYLE-CONTRACT.md section 3.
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

local function key_term(content)
  return wrap_inlines(
    '#text(fill: rgb("' .. KEY_TERM .. '"), weight: "bold", style: "italic")[',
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

  for name, bg in pairs(highlights) do
    if has(classes, 'highlight-' .. name) then
      return wrap_inlines('#highlight(fill: rgb("' .. bg .. '"))[', elem.content)
    end
  end

  if has(classes, 'term') then
    return key_term(elem.content)
  end

  if has(classes, 'tt') then
    return wrap_inlines('#text(font: "DejaVu Sans Mono")[', elem.content)
  end

  if has(classes, 'bold') then
    return wrap_inlines('#text(weight: "bold")[', elem.content)
  end

  for name, value in pairs(colors) do
    if has(classes, name) then
      return wrap_inlines('#text(fill: rgb("' .. value .. '"))[', elem.content)
    end
  end

  return elem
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

  if not is_typst then
    return elem
  end

  if has(classes, 'smaller') then
    return wrap_blocks('#text(size: 0.85em)[', elem.content)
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

return {
  {
    Para = Para,
    Span = Span,
    Strong = Strong,
    Div = Div,
    DefinitionList = DefinitionList,
  }
}
