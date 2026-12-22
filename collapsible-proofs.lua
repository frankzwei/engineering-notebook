-- Proofs default in collapsed state. Use {.proof collapse=false} to start in the expanded state.
function Div(div)
  if not div.classes:includes("proof") or not quarto.doc.is_format("html") then return end

  -- Reuse Quarto's formatted label, including any name or numbering.
  local first = div.content[1]
  if not first or (first.t ~= "Para" and first.t ~= "Plain") then return end
  local title = first.content[1]
  if not title or title.t ~= "Span" or not title.classes:includes("proof-title") then return end

  first.content:remove(1)
  if #first.content == 0 then div.content:remove(1) end

  local start = div.attributes.collapse == "false" and "<details open>" or "<details>"
  div.content:insert(1, pandoc.Plain{
    pandoc.RawInline("html", start .. "<summary>"),
    title,
    pandoc.RawInline("html", "</summary>")
  })
  div.content:insert(pandoc.RawBlock("html", "</details>"))
  return div
end