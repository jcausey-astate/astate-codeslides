--[[
Layout helper classes for the Typst format.  The Reveal side is the
"Layout helpers" section of reveal-code-slides.scss; STYLE-CONTRACT.md
section 7 lists them.

Runs at `pre-ast`, before Quarto turns callout divs into callouts (which
drops their classes) and before astate-slide-classes.lua turns size-classed
divs into raw Typst.  Each div keeps its other classes, so the later filters
still style it.

  .center              centred contents (a table moves as a whole; its cells
                       stay left-aligned, as in Reveal)
  .left-bar-<color>    a colour bar down the left edge
  .space-above-<N>     N em above / below (05 = 0.5, 075 = 0.75, 15 = 1.5,
  .space-below-<N>     175 = 1.75, 1..10)
  .pin-bottom          pinned to the bottom of the slide: marked
                       `astate-pinned`, which astate-slide-classes.lua floats
  .pin-right           shrunk to fit and pushed to the right edge (on a
                       `.column`, each block in it)
  .codelike            verbatim-looking box / inline code that parses markup
  .refbox              small grey box (`.tight`: no extra space above)
  .rounded-box         thin rounded outline
  .nowrap              (span) no line breaks inside
  .indent, .indent-N   left padding in 0.33in steps
  .hypothetical        shaded "what if" box with an optional title strip

The styling itself is in typst-template.typ; this filter only emits the
calls.  `.hypothetical`'s heading rewrite also runs for Reveal (see
hypothetical_heading below).
]]--

local is_typst = FORMAT:match('typst') ~= nil

-- $left-bar-colors in reveal-code-slides.scss
local bar_colors = {
  red = '#cc092f', blue = '#0000ff', green = '#006400', yellow = '#f0ad4e',
  orange = '#ffa500', purple = '#800080', black = '#000000',
  gray = '#777777', grey = '#777777',
}

local space_sizes = { ['05'] = 0.5, ['075'] = 0.75, ['15'] = 1.5, ['175'] = 1.75 }
local function space_size(name)
  return space_sizes[name] or tonumber(name)
end

-- Split the layout-helper classes out of `classes`.  Returns the remaining
-- classes and a table of what was found.  `.tight` is noted but kept: the
-- shared filter's spacing class still applies.
local function helper_classes(classes)
  local keep, found = pandoc.List(), {}
  for _, c in ipairs(classes) do
    local above = c:match('^space%-above%-(%d+)$')
    local below = c:match('^space%-below%-(%d+)$')
    local bar = c:match('^left%-bar%-(%a+)$')
    local indent = c:match('^indent%-([1-5])$')
    if above and space_size(above) then found.above = space_size(above)
    elseif below and space_size(below) then found.below = space_size(below)
    elseif bar and bar_colors[bar] then found.bar = bar_colors[bar]
    elseif indent then found.indent = tonumber(indent)
    elseif c == 'indent' then found.indent = 1
    elseif c == 'center' then found.center = true
    elseif c == 'pin-bottom' then found.pin = true
    elseif c == 'pin-right' then found.pin_right = true
    elseif c == 'codelike' then found.codelike = true
    elseif c == 'refbox' then found.refbox = true
    elseif c == 'rounded-box' then found.rounded = true
    elseif c == 'nowrap' then found.nowrap = true
    elseif c == 'hypothetical' then found.hypothetical = true
    else
      if c == 'tight' then found.tight = true end
      keep:insert(c)
    end
  end
  return keep, found
end

local function has_helper(found)
  for k in pairs(found) do
    if k ~= 'tight' then return true end
  end
  return false
end

-- A size class (`.small-75`), which `.codelike` gives way to as in the CSS.
local function is_size_class(c)
  return c:match('^small%-%d+$') or c:match('^large%-%d+$')
    or c == 'tiny' or c == 'scriptsize' or c == 'footnotesize' or c == 'small'
    or c == 'normalsize' or c == 'large' or c == 'Large' or c == 'LARGE'
    or c == 'huge' or c == 'Huge' or c == 'HUGE' or c == 'larger' or c == 'smaller'
end

local function any_size_class(classes)
  for _, c in ipairs(classes) do
    if is_size_class(c) then return true end
  end
  return false
end

local function raw(s) return pandoc.RawBlock('typst', s) end

local function wrap(open, blocks, close)
  local out = pandoc.List({ raw(open) })
  out:extend(blocks)
  out:insert(raw(close or ']'))
  return out
end

-- Wrap `blocks` as `found` asks, innermost first.  Space is explicit `v`,
-- not block spacing: Typst drops block spacing at the top of a page, where
-- Reveal keeps the margin.
local function helper_wrap(blocks, found, opts)
  opts = opts or {}
  local out = pandoc.List(blocks)
  if found.codelike then
    out = wrap(opts.sized and '#astate-codelike(size: none)[' or '#astate-codelike[', out)
  end
  if found.hypothetical then
    local open = '#astate-hypothetical['
    if opts.heading then
      local h = pandoc.List({ raw('#astate-hypothetical(heading: [') })
      h:insert(pandoc.Plain(opts.heading))
      h:insert(raw('])['))
      h:extend(out)
      h:insert(raw(']'))
      out = h
    else
      out = wrap(open, out)
    end
  end
  if found.refbox then
    out = wrap(found.tight and '#astate-refbox(tight: true)[' or '#astate-refbox[', out)
  end
  if found.rounded then
    out = wrap('#astate-rounded-box[', out)
  end
  if found.indent then
    out = wrap(string.format('#astate-indent(%d)[', found.indent), out)
  end
  if found.bar or found.center then
    local args = { 'width: 100%' }
    if found.bar then
      table.insert(args, 'stroke: (left: 0.2em + rgb("' .. found.bar .. '"))')
      table.insert(args, 'inset: (left: 0.5em)')
      table.insert(args, 'above: ' .. (found.above and '0pt' or '0.5em'))
      table.insert(args, 'below: ' .. (found.below and '0pt' or '0.5em'))
    end
    local open = '#block(' .. table.concat(args, ', ') .. ')['
    if found.center then
      out = wrap(open .. '#align(center)[#show table.cell: set align(left)\n', out, ']]')
    else
      out = wrap(open, out)
    end
  end
  if found.pin_right then
    out = wrap('#astate-pin-right[', out)
  end
  if found.above then
    out:insert(1, raw(string.format('#v(%sem)', found.above)))
  end
  if found.below then
    out:insert(raw(string.format('#v(%sem)', found.below)))
  end
  return out
end

-- The title of a `.hypothetical` box: a heading, a `.heading` div, or a
-- paragraph holding only a `.heading` span, as its first block.  Removes it
-- from `div` and returns its inlines.
local function take_heading(div)
  local first = div.content[1]
  if first == nil then return nil end
  local inl
  if first.t == 'Header' then
    inl = first.content
  elseif first.t == 'Div' and first.classes:includes('heading') then
    inl = pandoc.utils.blocks_to_inlines(first.content)
  elseif (first.t == 'Para' or first.t == 'Plain') and #first.content == 1
      and first.content[1].t == 'Span' and first.content[1].classes:includes('heading') then
    inl = first.content[1].content
  end
  if inl then
    div.content:remove(1)
  end
  return inl
end

-- A heading at the start of a div would start a new slide (or a vertical
-- sub-slide) in Reveal; make a `.hypothetical` box's opening heading a
-- `.heading` div, which the SCSS styles as the title strip.
local function hypothetical_heading(div)
  if not div.classes:includes('hypothetical') then return nil end
  local first = div.content[1]
  if first == nil or first.t ~= 'Header' then return nil end
  div.content[1] = pandoc.Div(pandoc.Plain(first.content), pandoc.Attr('', { 'heading' }))
  return div
end

-- A callout's size class (`.small-75`) would be lost along with its other
-- classes when Quarto builds the callout; move it to a wrapper div, which
-- astate-slide-classes.lua styles.
local function lift_callout_size(div)
  local is_callout = false
  for _, c in ipairs(div.classes) do
    if c:match('^callout') then is_callout = true end
  end
  if not is_callout then
    return div
  end
  local size, keep = pandoc.List(), pandoc.List()
  for _, c in ipairs(div.classes) do
    if is_size_class(c) then size:insert(c) else keep:insert(c) end
  end
  if #size == 0 then
    return div
  end
  div.classes = keep
  return pandoc.Div({ div }, pandoc.Attr('', size))
end

local function HelperDiv(div)
  local keep, found = helper_classes(div.classes)
  if not has_helper(found) then
    local lifted = lift_callout_size(div)
    return lifted ~= div and lifted or nil
  end
  div.classes = keep
  local heading = found.hypothetical and take_heading(div) or nil

  -- On a column, `.pin-right` pushes each block in it, not the column.
  if found.pin_right and keep:includes('column') then
    local content = pandoc.List()
    for _, b in ipairs(div.content) do
      content:extend(wrap('#astate-pin-right[', { b }))
    end
    div.content = content
    found.pin_right = nil
  end

  local out = helper_wrap({ lift_callout_size(div) }, found,
    { sized = any_size_class(keep), heading = heading })
  if found.pin then
    return pandoc.Div(out, pandoc.Attr('', { 'astate-pinned' }))
  end
  return out
end

-- On a code block, the spacing classes and `.pin-right` apply.
local function HelperCodeBlock(block)
  local keep, found = helper_classes(block.classes)
  if not (found.above or found.below or found.pin_right) then
    return nil
  end
  block.classes = keep
  return helper_wrap({ block },
    { above = found.above, below = found.below, pin_right = found.pin_right })
end

-- On an image alone in its paragraph, the spacing classes apply.
local function HelperPara(para)
  if #para.content ~= 1 or para.content[1].t ~= 'Image' then
    return nil
  end
  local img = para.content[1]
  local keep, found = helper_classes(img.classes)
  if not (found.above or found.below) then
    return nil
  end
  img.classes = keep
  return helper_wrap({ para }, { above = found.above, below = found.below })
end

-- Spans.  `.center` becomes a centred line of its own, as `display: block`
-- makes it; the others become boxes in the line.
local function HelperSpan(span)
  local keep, found = helper_classes(span.classes)
  if not (found.center or found.bar or found.codelike or found.rounded or found.nowrap) then
    return nil
  end
  span.classes = keep
  local opens, out = pandoc.List(), pandoc.List()
  if found.center then opens:insert('#align(center)[') end
  if found.bar then
    opens:insert('#box(stroke: (left: 0.2em + rgb("' .. found.bar ..
      '")), inset: (left: 0.5em), outset: (y: 0.15em))[')
  end
  if found.rounded then opens:insert('#astate-rounded-box-inline[') end
  if found.codelike then
    opens:insert('#astate-codelike-inline[')
  elseif found.nowrap then
    opens:insert('#box[')
  end
  for _, o in ipairs(opens) do out:insert(pandoc.RawInline('typst', o)) end
  out:insert(span)
  for _ = 1, #opens do out:insert(pandoc.RawInline('typst', ']')) end
  return out
end

if not is_typst then
  return { { Div = hypothetical_heading } }
end

return {
  {
    Div = HelperDiv,
    Span = HelperSpan,
    CodeBlock = HelperCodeBlock,
    Para = HelperPara,
  },
}
