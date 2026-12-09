-- Lua filter for automatic image sizing and alignment in Typst slides
--
-- Default behavior: images are centered and constrained to fit within the
-- available slide content area (width AND height), preserving aspect ratio.
--
-- Positioning classes: .left, .center, .right
-- Size classes: .full (100%), .large (80%), .medium (60%), .small (40%), .tiny (25%)
--   Size classes scale BOTH width and height caps proportionally.
-- Custom width: width="50%" attribute sets the width cap explicitly.
--   (Height cap remains at the full available height so tall images still fit.)

-- Height caps are absolute, not percentages.
--
-- Quarto wraps the image in an auto-width `#figure`, and a relative length
-- resolved against an auto-sized parent collapses toward the image's natural
-- size -- which is why a "100%" image came out around half the slide width. The
-- fix is to wrap it in a full-width block (see below), but a *relative* height
-- then resolves against that block and the image overflows onto its own page.
-- Absolute caps sidestep both problems.
--
-- Slide page is 250.5mm x 167mm (3:2), so the cap is 66% of slide height. The
-- revealjs format uses 1050 x 700 (3:2) of the same proportions, and the
-- size classes below step width consistently so a given image lands at the
-- same fraction of the slide either way.
local CONTENT_HEIGHT_CAP = '110mm'

local function get_alignment(elem)
  if elem.classes:includes('left') then
    return 'left'
  elseif elem.classes:includes('right') then
    return 'right'
  end
  return 'center'
end

-- Returns width cap and height cap as Typst dimension strings.
local function get_size(elem)
  local w = elem.attributes['width']
  local h = elem.attributes['height']
  local width_out, height_out

  -- Parse a single dimension value: percentage, bare number (->%), or absolute (e.g. 1in, 2.5cm).
  local function parse_dim(v)
    if not v then return nil end
    if v:match('^%d+%%$') then
      return v
    elseif v:match('^%d+$') then
      return v .. '%'
    elseif v:match('^%d*%.?%d+%a+$') then
      -- Absolute dimension with unit (in, cm, mm, pt, em, px, …) — pass through to Typst as-is.
      return v
    end
    return nil
  end

  width_out  = parse_dim(w)
  height_out = parse_dim(h)

  -- If the user specified explicit dimension(s), honour them exactly.
  -- Use "auto" for whichever axis was not specified so Typst preserves aspect ratio.
  if width_out or height_out then
    return width_out or 'auto', height_out or 'auto'
  end

  -- Named size classes scale both dimensions proportionally.
  if elem.classes:includes('full')   then return '100%', CONTENT_HEIGHT_CAP end
  if elem.classes:includes('large')  or elem.classes:includes('img-large')
    then return '80%', '88mm' end
  if elem.classes:includes('medium') then return '60%', '66mm' end
  if elem.classes:includes('small')  or elem.classes:includes('img-small')
    then return '40%', '44mm' end
  if elem.classes:includes('tiny')   or elem.classes:includes('img-tiny')
    then return '25%', '27.5mm' end
  if elem.classes:includes('right') then return '50%', 'auto' end

  -- Default: fill available area
  return '100%', CONTENT_HEIGHT_CAP
end

function Image(elem)
  local align = get_alignment(elem)
  local width, height = get_size(elem)
  local src = elem.src

  -- The wrapping block gives the percentages something real to resolve
  -- against; see the note on CONTENT_HEIGHT_CAP above.
  -- fit: contain keeps aspect ratio while respecting both width and height caps.
  local typst = string.format(
    '#block(width: 100%%)[#align(%s)[#image("%s", width: %s, height: %s, ' ..
    'fit: "contain")]]',
    align, src, width, height
  )

  return pandoc.RawInline('typst', typst)
end
