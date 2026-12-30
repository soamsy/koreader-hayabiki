--- Notes like Yomitan's in anki.koplugin, for words of this plugin's dictionaries.
-- The expression and the glossary go to the word and glossary fields of that plugin's profile.

local furigana = require("hayabiki/furigana")
local logger = require("logger")
local mime = require("mime")
local sha2 = require("ffi/sha2")
local util = require("util")

local Anki = {
    FIELDS = { reading = "Word Reading", query = "", pitch = "Pitch Accent", furigana = "Word Furigana", cover = "" }, -- Anki ignores the ones a note lacks
    settings = {},
}

local conf -- anki.koplugin's settings

local function anki_furigana(expression, reading)
    local result = ""
    for i, piece in ipairs(furigana(expression, reading)) do
        if piece.rt then
            local ruby_space = i > 1 and " " or ""
            result = result .. ruby_space .. piece.text .. "[" .. piece.rt .. "]"
        else
            result = result .. piece.text
        end
    end
    return result
end

-- Same output as Yomitan's {pitch-accent-positions}.
local function render_pitch(positions)
    local items = {}
    for i, position in ipairs(positions) do
        items[i] = ('<span style="display: inline;"><span>[</span><span>%s</span><span>]</span></span>'):format(position)
    end
    if #items == 1 then
        return items[1]
    end
    return "<ol><li>" .. table.concat(items, "</li><li>") .. "</li></ol>"
end

-- "HLLH" counts as its first drop, as in Yomitan's plain positions.
local function downstep(position)
    if type(position) == "number" then return position end
    return (position:find("HL", 1, true)) or 0
end

local function pitch_positions(pitches)
    local positions, seen = {}, {}
    for _, dictionary in ipairs(pitches) do
        for _, item in ipairs(dictionary.items) do
            local position = downstep(item.position)
            if not seen[position] then
                seen[position] = true
                positions[#positions + 1] = position
            end
        end
    end
    return positions
end

-- "Author - Title (39/789)" -> "Title". The plugin always writes the author
-- first ("N/A" when the book has none), so exactly that prefix is removed:
-- a " - " inside the title itself is kept.
local function clean_source(fields, author)
    local name = conf.meta_field:get_value()
    local value = name and fields[name]
    if not value then
        return
    end
    value = value:gsub("%s*%(%d+/%d+%)$", "")
    local prefix = (author or "N/A") .. " - "
    if value:sub(1, #prefix) == prefix then
        value = value:sub(#prefix + 1)
    end
    fields[name] = value
end

-- The plugin wraps the looked-up word in <b></b> inside the sentence
-- (ankinote.lua, get_word_context); the sentence goes to Anki without it.
local function unbold_context(fields)
    local name = conf.context_field:get_value()
    if name and type(fields[name]) == "string" then
        fields[name] = fields[name]:gsub("</?b>", "")
    end
end

-- After a link, or a word typed in the popup, the plugin gives that word as the sentence.
-- The text selected in the book is still there: returns it, with its sentence put back.
local function selected_in_book(note, fields)
    local selected = note.ui and note.ui.highlight and note.ui.highlight.selected_text
    if note.contextual_lookup or not selected or not selected.text then return end
    local params, name = note.context.params, conf.context_field:get_value()
    local ok, before, after = pcall(note.get_custom_context, note, params.prev_s, params.prev_c, params.post_s, params.post_c)
    if ok and name then fields[name] = before .. selected.text .. after end
    return selected.text
end

-- Leading/trailing whitespace, including what %s misses: the ideographic
-- space U+3000 that indents Japanese paragraphs and the no-break space U+00A0.
local EDGE_SPACES = { "%s+", "\227\128\128", "\194\160" }

local function strip(text)
    local before
    repeat
        before = text
        for _, space in ipairs(EDGE_SPACES) do
            text = text:gsub("^" .. space, ""):gsub(space .. "$", "")
        end
    until text == before
    return text
end

local function strip_fields(fields)
    for name, value in pairs(fields) do
        if type(value) == "string" then
            fields[name] = strip(value)
        end
    end
end

local function fill_fields(fields, card, query)
    local names = Anki.fields()
    local values = {
        [conf.word_field:get_value()] = card.expression,
        [conf.def_field:get_value()] = card.glossary(Anki.settings.anki_supercompact ~= false),
        [names.reading] = card.reading,
        [names.query] = query,
        [names.furigana] = anki_furigana(card.expression, card.reading),
    }
    local positions = pitch_positions(card.pitches)
    if #positions > 0 then
        values[names.pitch] = render_pitch(positions)
    end
    values[""] = nil
    for name, value in pairs(values) do
        fields[name] = value
    end
end

local COVER_WIDTH = 300
local COVER_QUALITY = 85

local function cover_picture(ui, field)
    local bookinfo, document = ui and ui.bookinfo, ui and ui.document
    if not (bookinfo and document) then return end
    local cover = bookinfo:getCoverImage(document)
    if not cover then return end
    local width, height = cover:getWidth(), cover:getHeight()
    if width > COVER_WIDTH then
        local RenderImage = require("ui/renderimage")
        cover = RenderImage:scaleBlitBuffer(cover, COVER_WIDTH, math.floor(height * COVER_WIDTH / width), true)
    end
    local path = require("datastorage"):getDataDir() .. "/cache/hayabiki-cover.jpg"
    local written = cover:writeToFile(path, "jpg", COVER_QUALITY)
    cover:free()
    local file = written and io.open(path, "rb")
    local data = file and file:read("*a")
    if file then file:close() end
    os.remove(path)
    if not data or data == "" then return end
    local book = util.partialMD5(document.file) or sha2.md5(document.file or "")
    return { data = mime.b64(data), filename = "hayabiki_cover_" .. book .. ".jpg", deleteExisting = true, fields = { field } }
end

local Extension = {}

function Extension:run(note)
    local result = self.popup_dict.results[self.popup_dict.dict_index]
    if not result or not result.hayabiki then return note end
    local meta = self.ui and self.ui.document and self.ui.document._anki_metadata
    clean_source(note.fields, meta and rawget(meta, "author"))
    unbold_context(note.fields)
    local selected = selected_in_book(self, note.fields)
    fill_fields(note.fields, result.hayabiki, selected or self.popup_dict.word)
    strip_fields(note.fields)
    local cover_field = Anki.fields().cover
    if cover_field ~= "" and conf.image_field:get_value() then
        logger.warn("hayabiki: no book cover, the Anki plugin already has an image field")
    elseif cover_field ~= "" then
        note.picture = cover_picture(self.ui, cover_field)
    end
    return note
end

--- The names of the note's fields, "" for one left out.
function Anki.fields()
    local fields = {}
    for key, name in pairs(Anki.FIELDS) do
        fields[key] = Anki.settings.anki_fields and Anki.settings.anki_fields[key] or name
    end
    return fields
end

function Anki.available()
    return package.loaded.ankinote ~= nil and package.loaded.anki_configuration ~= nil
end

--- Adds itself after the extensions enabled in anki.koplugin, without a file there.
function Anki.hook(settings)
    Anki.settings = settings
    local AnkiNote = package.loaded.ankinote
    if not Anki.available() or not AnkiNote.load_extensions or AnkiNote._hayabiki_load_extensions then return end
    conf = package.loaded.anki_configuration
    AnkiNote._hayabiki_load_extensions = AnkiNote.load_extensions
    AnkiNote.load_extensions = function(note, ...)
        note:_hayabiki_load_extensions(...)
        if Anki.settings.anki == false then return end
        local extension = setmetatable({}, { __index = note })
        extension.run = function(_, data)
            local ok, err = pcall(Extension.run, extension, data)
            if not ok then logger.err("hayabiki: Anki note:", err) end
            return data
        end
        table.insert(note.extensions, extension)
    end
end

return Anki
