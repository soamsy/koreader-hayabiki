local helper = require("helper")
local check = helper.check

local function field(name) return { get_value = function() return name end } end
package.loaded.anki_configuration = {
    word_field = field("Expression"), def_field = field("English"),
    meta_field = field("Source"), context_field = field("Sentence"),
}
package.loaded.logger = { err = print }
-- anki.koplugin's note, reduced to what loads and runs extensions.
local AnkiNote = { load_extensions = function(self) self.extensions = {} end }
AnkiNote.__index = AnkiNote
package.loaded.ankinote = AnkiNote
local Anki = require("hayabiki/anki")
local settings = { anki_fields = { reading = "Reading", query = "Query", pitch = "Pitch", furigana = "" } }
Anki.hook(settings)
Anki.hook(settings)
local Extension = setmetatable({}, AnkiNote)

local function run(result, word)
    Extension.popup_dict = { word = word, results = { result }, dict_index = 1 }
    Extension:load_extensions()
    local note = { fields = {
        Expression = word, English = "raw", Source = "N/A - 本 - 上 (39/789)", Sentence = "　彼は<b>" .. word .. "</b>だ",
    } }
    for _, extension in ipairs(Extension.extensions) do note = extension:run(note) end
    return note.fields
end

local fields = run({ hayabiki = {
    expression = "食べ物", reading = "たべもの", glossary = function() return "<ol></ol>" end,
    pitches = {
        { title = "a", items = { { position = 3 }, { position = "LHLL" } } },
        { title = "b", items = { { position = 3 } } },
    },
} }, "食べ物")
check(fields.Expression == "食べ物" and fields.Furigana == nil, "plain word, furigana only when named")
check(fields.English == "<ol></ol>" and fields.Reading == "たべもの", "glossary, reading")
check(select(2, fields.Pitch:gsub("<li>", "")) == 2 and fields.Pitch:find("<span>2</span>", 1, true), "pitches without repeats")
check(fields.Source == "本 - 上" and fields.Sentence == "彼は食べ物だ", "source and sentence cleaned")

-- As anki.koplugin after a link: the sentence is only the word.
Extension.ui = { highlight = { selected_text = { text = "挙げ句" } } }
Extension.context = { params = { prev_s = 1, prev_c = 0, post_s = 1, post_c = 0 } }
Extension.get_custom_context = function() return "その", "に自殺しちゃって。" end
fields = run({ hayabiki = { expression = "挙句", reading = "あげく", glossary = function() return "" end, pitches = {} } }, "挙句")
check(fields.Sentence == "その挙げ句に自殺しちゃって。" and fields.Query == "挙げ句" and fields.Expression == "挙句", "sentence of the book after a link")
Extension.contextual_lookup = true
fields = run({ hayabiki = { expression = "挙句", reading = "", glossary = function() return "" end, pitches = {} } }, "挙句")
check(fields.Sentence == "彼は挙句だ" and fields.Query == "挙句" and fields.Expression == "挙句", "otherwise the plugin's own")
Extension.ui = nil

fields = run({ definition = "x" }, "名前")
check(fields.English == "raw" and fields.Sentence == "　彼は<b>名前</b>だ", "notes of other dictionaries are left alone")
check(#Extension.extensions == 1, "added once")

local card = { hayabiki = { expression = "犬", reading = "いぬ", glossary = function() return "g" end, pitches = {} } }
settings.anki_fields = { reading = "Kana", query = "Query", pitch = "Pitch", furigana = "" }
fields = run(card, "犬")
check(fields.Kana == "いぬ" and fields.Reading == nil and fields[""] == nil and fields.Query == "犬", "field names")
settings.anki_fields = nil
fields = run({ hayabiki = { expression = "食べ物", reading = "たべもの", glossary = function() return "" end, pitches = { { title = "a", items = { { position = 3 } } } } } }, "食べ物")
check(fields["Word Furigana"] == "食[た]べ 物[もの]", "furigana in Anki's format")
check(fields["Word Reading"] == "たべもの" and fields["Pitch Accent"] ~= nil and fields.Query == nil and fields[""] == nil, "default field names")
local requested
card.hayabiki.glossary = function(supercompact) requested = supercompact return "g" end
settings.anki_fields = nil
run(card, "犬")
check(requested == true, "definitions are cleaned by default")
settings.anki_supercompact = false
run(card, "犬")
check(requested == false, "super compact definitions turned off")
settings.anki_supercompact = nil
settings.anki = false
check(run(card, "犬").English == "raw", "turned off")
