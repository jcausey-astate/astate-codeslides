--[[
Keep block quotes that begin with a list.

Pandoc's HTML slide writer special-cases a BlockQuote whose first block is a
BulletList, OrderedList, or DefinitionList: it drops the <blockquote> and flips
the list to incremental, tagging every item `.fragment`. Unrevealed fragments
are `visibility: hidden`, so the quoted text renders invisible (and
unselectable) until you arrow through it.

Wrapping the quote's content in a Div defeats that pattern match, so the
<blockquote> survives and the list renders all at once.

Quarto applies this scaffold to BulletList only (quarto-dev/quarto-cli#7715);
this covers OrderedList and DefinitionList too. It is a no-op where Quarto has
already scaffolded, since the first block is then a Div rather than a list.
]]--

local scaffolded = {
  BulletList = true,
  OrderedList = true,
  DefinitionList = true,
}

return {
  {
    BlockQuote = function(el)
      if not quarto.doc.is_format("revealjs") then
        return nil
      end
      local first = el.content[1]
      if first ~= nil and scaffolded[first.t] then
        el.content = pandoc.Div(el.content, pandoc.Attr('', {'blockquote-list-scaffold'}))
        return el
      end
    end
  }
}
