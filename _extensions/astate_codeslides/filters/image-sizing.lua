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

  -- Reveal caps an image at its container's width (`max-width`), so a
  -- width over 100% (e.g. to enlarge a picture inside a column) stops there.
  local pct = width_out and tonumber(width_out:match('^(%d+)%%$'))
  if pct and pct > 100 then
    width_out = '100%'
  end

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

-- SVG sanitizing for Typst.
--
-- draw.io (and other dark-mode-aware tools) export colours twice: once as a
-- presentation attribute (fill="#cbeefb") and again in an inline style using
-- the CSS light-dark() function (style="fill: light-dark(rgb(...), rgb(...))").
-- The inline style wins, but Typst's SVG renderer (resvg) can't parse
-- light-dark(), so the fill falls back to the SVG default -- solid black.
-- We rewrite every light-dark(a, b) to its light value `a` and point Typst at
-- the cleaned copy.
--
-- The copy is written to <project>/.quarto/astate-svg/ (Quarto's scratch dir,
-- normally git-ignored; Quarto runs typst with --root <project>, so it's
-- readable from any deck) instead of being inlined as bytes("..."): Typst
-- underlines the whole source span of a warning (e.g. "image contains foreign
-- object"), and a multi-kilobyte inline string buries the message.

-- Replace light-dark(a, b) with a. %b() matches balanced parentheses, so
-- nested rgb(...) arguments are handled; the comma split is depth-aware.
local function strip_light_dark(s)
  return (s:gsub('light%-dark(%b())', function(args)
    local inner = args:sub(2, -2)
    local depth = 0
    for i = 1, #inner do
      local c = inner:sub(i, i)
      if c == '(' then
        depth = depth + 1
      elseif c == ')' then
        depth = depth - 1
      elseif c == ',' and depth == 0 then
        return (strip_light_dark(inner:sub(1, i - 1)):match('^%s*(.-)%s*$'))
      end
    end
    return inner
  end))
end

local function read_file(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local data = f:read('a')
  f:close()
  return data
end

local function input_dir()
  if quarto and quarto.doc and quarto.doc.input_file then
    return pandoc.path.directory(quarto.doc.input_file)
  end
  return pandoc.system.get_working_directory()
end

-- Locate a local SVG referenced by `src`, trying the working directory first
-- and then the input document's directory. Returns its contents and path.
local function read_local_svg(src)
  if not src:lower():match('%.svg$') or src:match('^%a[%w+.-]*://') then
    return nil
  end
  for _, path in ipairs({ src, pandoc.path.join({ input_dir(), src }) }) do
    local data = read_file(path)
    if data then return data, path end
  end
end

-- Encode a Lua string as a Typst string literal.
local function typst_string(s)
  s = s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\r', '\\r'):gsub('\n', '\\n')
  return '"' .. s .. '"'
end

-- Absolute path with `.` and `..` segments resolved (pandoc.path.normalize
-- leaves `..` alone, so slides/../images/x.svg wouldn't match images/x.svg).
local function absolute(path)
  if not pandoc.path.is_absolute(path) then
    path = pandoc.path.join({ pandoc.system.get_working_directory(), path })
  end
  local parts = {}
  for _, seg in ipairs(pandoc.path.split(pandoc.path.normalize(path))) do
    if seg == '..' then
      if #parts > 1 then table.remove(parts) end
    elseif seg ~= '.' then
      table.insert(parts, seg)
    end
  end
  return pandoc.path.join(parts)
end

-- Write the sanitized `svg` for source file `source_path` into the cache dir,
-- mirroring the source's project-relative path (images/foo.svg ->
-- .quarto/astate-svg/images/foo.svg). One cache file per source, overwritten
-- only when its content changes, so stale versions never pile up.
-- Returns the cache path relative to the input document (forward slashes, as
-- Typst expects), or nil if it couldn't be written.
local function write_cached_svg(source_path, svg)
  local project_dir = (quarto and quarto.project and quarto.project.directory)
    or input_dir()
  local rel = pandoc.path.make_relative(absolute(source_path),
    absolute(project_dir), true):gsub('\\', '/')
  -- Sources outside the project: keep them inside the cache dir.
  rel = rel:gsub('%.%./', '_parent_/')
  local path = pandoc.path.join({ project_dir, '.quarto', 'astate-svg', rel })

  if read_file(path) ~= svg then
    pcall(pandoc.system.make_directory, pandoc.path.directory(path), true)
    local f = io.open(path, 'wb')
    if not f then return nil end
    f:write(svg)
    f:close()
  end
  return (pandoc.path.make_relative(absolute(path), absolute(input_dir()), true)
    :gsub('\\', '/'))
end

-- Returns the Typst expression for the image source: the original path, or
-- the path of a sanitized copy when the original would render wrongly.
local function image_source(src)
  local svg, source_path = read_local_svg(src)
  if svg and svg:find('light-dark(', 1, true) then
    local clean = strip_light_dark(svg)
    local cached = write_cached_svg(source_path, clean)
    if cached then return '"' .. cached .. '"' end
    -- Couldn't write the cache: inline the bytes (noisier warnings, same render).
    return 'bytes(' .. typst_string(clean) .. ')'
  end
  return '"' .. src .. '"'
end

function Image(elem)
  local align = get_alignment(elem)
  local src = image_source(elem.src)

  -- Reveal's auto-stretch (marked by astate-slide-classes.lua): natural size
  -- here; `astate-stretch` in the template scales it to the space left.
  if elem.classes:includes('astate-stretch-img') then
    return pandoc.RawInline('typst', string.format(
      '#align(%s)[#image(%s)<astate-stretch-img>]', align, src))
  end

  local width, height = get_size(elem)

  -- The wrapping block gives the percentages something real to resolve
  -- against; see the note on CONTENT_HEIGHT_CAP above.
  -- fit: contain keeps aspect ratio while respecting both width and height caps.
  local typst = string.format(
    '#block(width: 100%%)[#align(%s)[#image(%s, width: %s, height: %s, ' ..
    'fit: "contain")]]',
    align, src, width, height
  )

  return pandoc.RawInline('typst', typst)
end
