-- Pandoc filter for tools/pdf.py: figures, boxes, and links into the repository.
local chapter = os.getenv("PDF_CHAPTER")
local repository = os.getenv("PDF_REPOSITORY")
local count = 0

local KINDS = { "Try it", "Drupalism", "Warning", "Under the hood", "Coming from WordPress", "On Drupal CMS" }

local function str(s)
  return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

local function typst(inlines)
  return (pandoc.write(pandoc.Pandoc({ pandoc.Plain(inlines) }), "typst"):gsub("%s+$", ""))
end

local function arguments(image)
  count = count + 1
  return string.format("(%s, %s, %s)", str(chapter .. ":" .. count),
    str(pandoc.path.filename(image.src)), str(pandoc.utils.stringify(image.caption)))
end

local function figure(image, caption)
  return pandoc.RawBlock("typst", "#shot" .. arguments(image) .. "[" .. (caption and typst(caption) or "") .. "]")
end

-- ![Alt](images/x.png), with *Figure N.N: Caption* on the next line.
-- Text right under an image becomes a paragraph of its own. Images inside a line
-- of text ("off -> on") stay there.
function Para(p)
  local c = p.content
  if #c > 0 and c[1].t == "Image" then
    if #c == 1 then return figure(c[1]) end
    if c[2].t == "SoftBreak" then
      if #c == 3 and c[3].t == "Emph" then return figure(c[1], c[3].content) end
      local rest = pandoc.Inlines({})
      for i = 3, #c do rest:insert(c[i]) end
      return { figure(c[1]), pandoc.Para(rest) }
    end
  end
  return p:walk({ Image = function(image)
    return pandoc.RawInline("typst", "#shot-inline" .. arguments(image))
  end })
end

function BlockQuote(b)
  local text, kind = pandoc.utils.stringify(b.content[1] or ""), "Note"
  for _, k in ipairs(KINDS) do
    if text:sub(1, #k) == k then kind = k end
  end
  local out = pandoc.Blocks({ pandoc.RawBlock("typst", "#note-box(" .. str(kind) .. ")[") })
  out:extend(b.content)
  out:insert(pandoc.RawBlock("typst", "]"))
  return out
end

function Link(l)
  if l.target:match("^%.%./") then
    l.target = repository .. "/blob/main/" .. l.target:gsub("^%.%./", "")
    return l
  end
end
