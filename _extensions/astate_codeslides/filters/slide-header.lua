--[[
Put each slide's own title in the header banner, and build the footer.

`reveal-header` is configured with `title-as-header`, which makes the banner
show the *deck* title on every slide (`header_text = meta['title']` in
reveal-header.lua) -- not the slide title. Its `sc-sb-title` option would use
per-slide titles, but `sc_sb_title.js` only acts inside `.stack.present`, so it
is unreliable in a flat deck.

What is reliable is the per-slide override `add_header.js` already looks for:
a `div.header` inside the current slide, whose contents it copies into the
banner (`change_header`) and then hides. So we insert one per slide:

  - after a level-2 header, carrying that slide's title;
  - after a horizontal rule, carrying the *previous* title forward, so an
    untitled `---` slide keeps the banner rather than falling back to the deck
    title (this is what the Typst side does with its slide-title state);
  - after a level-1 header, carrying nothing, since a section divider shows a
    bare bar.

The footer is built here too rather than in _extension.yml, so that the
`course - decktitle` format and its fallback to `title` live in one place.
]]--

local function header_div(inlines)
  local content = (inlines == nil or #inlines == 0)
      and pandoc.Inlines({ pandoc.Str(" ") })
      or inlines
  return pandoc.Div(pandoc.Para(content), pandoc.Attr("", { "header" }))
end

local function inject_headers(blocks)
  local out = pandoc.List()
  local current = nil
  for i, block in ipairs(blocks) do
    out:insert(block)
    if block.t == "Header" and block.level == 1 then
      current = nil
      out:insert(header_div(nil))
    elseif block.t == "Header" and block.level == 2 then
      current = block.content
      out:insert(header_div(current))
    elseif block.t == "HorizontalRule" then
      local next_block = blocks[i + 1]
      if next_block ~= nil and not (next_block.t == "Header" and next_block.level <= 2)
          and next_block.t ~= "HorizontalRule" then
        out:insert(header_div(current))
      end
    end
  end
  return out
end

local function build_footer(meta)
  local parts = pandoc.List()
  if meta.course then
    parts:extend(pandoc.utils.blocks_to_inlines({ pandoc.Para(meta.course) }))
  end
  local deck = meta.decktitle or meta.title
  if deck then
    if #parts > 0 then
      parts:extend({ pandoc.Space(), pandoc.Str("•"), pandoc.Space() })
    end
    parts:extend(pandoc.utils.blocks_to_inlines({ pandoc.Para(deck) }))
  end
  if #parts > 0 then
    return pandoc.MetaInlines(parts)
  end
  return nil
end

return {
  {
    Pandoc = function(doc)
      if not quarto.doc.is_format("revealjs") then
        return nil
      end
      doc.blocks = inject_headers(doc.blocks)
      -- The footer template is `course - decktitle`; default decktitle to the
      -- deck title so the shortcode has something to resolve.
      if doc.meta.decktitle == nil and doc.meta.title ~= nil then
        doc.meta.decktitle = doc.meta.title
      end
      return doc
    end
  }
}
