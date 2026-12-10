--[[
Quarto's multi-column layout for Typst:

    :::: {.columns}
    ::: {.column width="40%"}
    ...
    :::
    ::: {.column width="60%"}
    ...
    :::
    ::::

becomes a one-row `#grid(...)` whose column widths match Reveal's.

Matching Reveal
---------------
Reveal lays `.column` divs out as inline blocks of exactly the given width with
no gap between them; authors who want space add a spacer column (e.g. a
`width="4%"` column holding `\`).  So the grid has no gutter: a gutter would
be added on top of widths that already sum to 100% and push the last column
past the slide edge.  Reveal's columns are table cells, so a column without a
width is sized to its content by table auto-layout; Typst's `auto` grid
columns do the same.  Cells are top-aligned, as Reveal's are.

Classes on the `.columns` and `.column` divs (`.small-70` etc.) have already
been applied by astate-slide-classes.lua, which keeps both divs in place for
this filter.
]]--

local List = require 'pandoc.List'

-- Typst width for a `.column`'s `width` attribute.
local function typst_width(width)
  if width == nil or width == '' then
    return 'auto'
  end
  width = width:gsub('%s+', '')
  if width:match('^[%d.]+$') then
    -- A bare number is a percentage in Quarto's column syntax.
    return width .. '%'
  end
  if width:match('^[%d.]+%%$') or width:match('^[%d.]+fr$')
      or width:match('^[%d.]+em$') or width:match('^[%d.]+pt$')
      or width:match('^[%d.]+cm$') or width:match('^[%d.]+mm$')
      or width:match('^[%d.]+in$') then
    return width
  end
  if width:match('^[%d.]+px$') then
    -- Reveal's slide is 1050px wide; keep the same share of the page.
    local px = tonumber(width:match('^([%d.]+)'))
    return string.format('%.2f%%', px / 1050 * 100)
  end
  return 'auto'
end

function Div(el)
  if not el.classes:includes('columns') then
    return nil
  end

  local widths, cells = {}, {}
  for _, child in ipairs(el.content) do
    if child.t == 'Div' and child.classes:includes('column') then
      table.insert(widths, typst_width(child.attributes['width']))
      table.insert(cells, child.content)
    end
  end
  if #cells == 0 then
    return nil
  end

  local blocks = List:new()
  blocks:insert(pandoc.RawBlock('typst',
    '#grid(\n  columns: (' .. table.concat(widths, ', ') ..
    (#widths == 1 and ',' or '') .. '),\n  gutter: 0pt,\n  align: top,\n'))
  for i, content in ipairs(cells) do
    blocks:insert(pandoc.RawBlock('typst', '  ['))
    blocks:extend(content)
    blocks:insert(pandoc.RawBlock('typst', '  ]' .. (i < #cells and ',' or '')))
  end
  blocks:insert(pandoc.RawBlock('typst', ')'))
  return blocks
end
