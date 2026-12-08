-- Code blocks over 5 lines fold into <details>. A document can opt out of
-- starting folded with "#+UNFOLD_CODE: t" in its org header: blocks still
-- fold, they just render <details open>. Meta runs in a separate first pass
-- so the flag is known before any CodeBlock is visited.

local unfold = false

local function countLines(text)
  local count = 1
  for _ in text:gmatch("\n") do
    count = count + 1
  end
  return count
end

-- Same scrape metadata.lua does: unknown "#+KEY: value" org keywords survive
-- only as leading RawBlocks (pandoc's org reader keeps just title & friends in
-- meta), and this filter runs before metadata.lua in the pandoc arg order.
local function scanKeywords(doc)
  for _, block in ipairs(doc.blocks) do
    if block.t == "RawBlock" and block.format == "org" then
      local key, value = block.text:match("^#%+([%w_]+):%s*(.-)%s*$")
      if key and string.lower(key) == "unfold_code" and value ~= "nil" then
        unfold = true
      end
    elseif block.t ~= "RawBlock" then
      break
    end
  end
  return doc
end

local function codeBlock(el)
  if el.attr.classes[1] == "raw" then
    return pandoc.RawBlock("html", "<figure><pre>" .. el.text .. "</pre></figure>")
  end

  if el.attr.classes[1] == "example" then
    return pandoc.RawBlock("html", "<figure><pre>" .. el.text .. "</pre></figure>")
  end

  if el.attr.classes[1] == "scadclj" then
    el.attr.classes = {"clojure"}
  end

  local rendered = pandoc.write(
    pandoc.Pandoc({ pandoc.CodeBlock(el.text, el.attr) }), -- Wrap block in a document
    "html"
  )

  if countLines(el.text) > 5 then
    local open = unfold and " open" or ""
    return pandoc.RawBlock("html", '<details' .. open .. '><summary> ' ..
                         pandoc.utils.stringify(el.classes) ..
                         ' code block</summary><code>' ..
                         rendered ..
                         '</code></details>')
  else
    return pandoc.RawBlock("html", '<code>' .. rendered .. '</code>')
  end
end

return {
  { Pandoc = scanKeywords },
  { CodeBlock = codeBlock },
}
