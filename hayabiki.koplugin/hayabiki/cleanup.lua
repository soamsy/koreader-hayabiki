local Cleanup = {}

local BREAKING_TAGS = {
    div = true, p = true, li = true, ul = true, ol = true, br = true, table = true, tr = true, details = true, summary = true,
}
local SKIPPED_TAGS = { rt = true, rp = true, img = true }
local SKIPPED_CONTENT = { ["extra-info"] = true, forms = true, attribution = true }
local MAX_DEPTH = 100
local UTF8_CHAR = "[\194-\244][\128-\191]*"

local NUMBERS = {}
for char in ("１２３４５６７８９一二三四五六七八九"):gmatch(UTF8_CHAR) do NUMBERS[char] = true end

local function insensitive(word)
    return (word:gsub("%a", function(letter) return "[" .. letter:lower() .. letter:upper() .. "]" end))
end

local REMOVED = {
    "%(三省堂.-%)",
    "%(明鏡.-%)",
    "%(大辞泉.-%)",
    "%(新明解.-%)",
    "%(.-" .. insensitive("KireiCake") .. "%)",
    "%(.-" .. insensitive("JMDict") .. " %(" .. insensitive("English") .. "%)%)",
    "（動.-）",
    "（.-五）",
    "⇔.*",
    "―する／",
    "―する",
    "―な／",
    "―な",
    "―に／",
    "―に",
    "―と／",
    "―と",
    "〈.-〉",
    "〔.-〕$",
}

local function flatten(items)
    local lines, current = {}, {}
    local function flush()
        lines[#lines + 1] = table.concat(current)
        current = {}
    end
    local function addText(text)
        text = text:gsub("\194\160", " ")
        local start = 1
        while true do
            local stop = text:find("\n", start, true)
            if not stop then
                current[#current + 1] = text:sub(start)
                return
            end
            current[#current + 1] = text:sub(start, stop - 1)
            flush()
            start = stop + 1
        end
    end
    local function visit(node, depth)
        if depth > MAX_DEPTH then return end
        if type(node) == "string" then
            addText(node)
        elseif type(node) == "table" and type(node.tag) == "string" then
            local data = type(node.data) == "table" and node.data or {}
            if SKIPPED_TAGS[node.tag] or data.class == "tag" or SKIPPED_CONTENT[data.content] then return end
            local breaks = BREAKING_TAGS[node.tag]
            if breaks then flush() end
            visit(node.content, depth + 1)
            if breaks then flush() end
        elseif type(node) == "table" then
            for _, child in ipairs(node) do visit(child, depth + 1) end
        end
    end
    for _, item in ipairs(items) do
        if type(item) == "string" then
            addText(item)
        elseif type(item) == "table" and item.type == "text" and type(item.text) == "string" then
            addText(item.text)
        elseif type(item) == "table" and item.type == "structured-content" then
            visit(item.content, 0)
        end
        flush()
    end
    return lines
end

local function trim(text)
    local previous
    repeat
        previous = text
        text = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^\227\128\128", ""):gsub("\227\128\128$", "")
    until text == previous
    return text
end

local function stripQuotes(line)
    for _ = 1, 3 do
        if line:sub(-3) ~= "」" then break end
        local last, from = nil, 1
        while true do
            local found = line:find("「", from, true)
            if not found then break end
            last, from = found, found + 3
        end
        if not last then break end
        line = line:sub(1, last - 1)
    end
    return line
end

local function stripNumber(line)
    local rest = line:match("^%((.*)$") or line:match("^（(.*)$")
    if rest then
        local char = rest:match("^" .. UTF8_CHAR)
        if char and NUMBERS[char] then
            local tail = rest:sub(#char + 1)
            tail = tail:match("^%)(.*)$") or tail:match("^）(.*)$")
            if tail then return tail end
        end
    end
    return (line:gsub("^\226\145[\160-\168]", ""))
end

local function clean(line)
    line = line:gsub("%-%-vi", "", 1):gsub("%-%-vt", "", 1)
    line = stripQuotes(line)
    for _, pattern in ipairs(REMOVED) do
        line = line:gsub(pattern, "")
    end
    return trim(stripNumber(line))
end

local function unique(lines)
    local last = {}
    for i, line in ipairs(lines) do last[line] = i end
    local found = {}
    for i, line in ipairs(lines) do
        if last[line] == i then found[#found + 1] = line end
    end
    return found
end

local function isPitchMarker(line)
    return line:find("%[%d%]") ~= nil and (line:gsub("%[%d%]", "")):match("^%s*$") ~= nil
end

local function isDefinition(line)
    if not line:find("。", 1, true) then return false end
    if line:sub(1, #"[表記]") == "[表記]" then return false end
    return not (line:sub(1, #"「") == "「" and line:sub(-#"に同じ。") == "に同じ。")
end

function Cleanup.lines(items)
    local definitions, english, backup = {}, {}, {}
    for _, line in ipairs(flatten(items)) do
        line = clean(line)
        if line:find("[a-zA-Z][a-zA-Z][a-zA-Z]") then
            english[#english + 1] = line
        elseif line ~= "" and not isPitchMarker(line) then
            local target = isDefinition(line) and definitions or backup
            target[#target + 1] = line
        end
    end
    for _, lines in ipairs({ definitions, english, backup }) do
        lines = unique(lines)
        if #lines > 0 then return lines end
    end
    return {}
end

return Cleanup
