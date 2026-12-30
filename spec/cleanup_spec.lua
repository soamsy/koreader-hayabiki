local helper = require("helper")
local Cleanup = require("hayabiki/cleanup")

local function broken(html)
    local content = {}
    for piece in (html .. "<br>"):gmatch("(.-)<br>") do
        content[#content + 1] = piece
        content[#content + 1] = { tag = "br" }
    end
    return { { type = "structured-content", content = content } }
end

helper.eq(Cleanup.lines({ { type = "structured-content", content = { tag = "div", content = {
    { tag = "i", content = "(n, KireiCake)" }, " ",
    { tag = "ul", content = { { tag = "li", content = "good appetite and good bowel movements" }, { tag = "li", content = "enjoying one's food and having regular stools" } } },
} } } }),
    { "good appetite and good bowel movements", "enjoying one's food and having regular stools" }, "english lines when nothing else is left")

helper.eq(Cleanup.lines(broken([==[■一■ （動カ五［四］）<br>□一□（他動詞）<br>（１）物に手をかけて近くへ寄せる。《引》<br>〔綱や網の場合は「曳く」とも書く〕<br>（ア）物に手をかけて力を入れ，全体を自分の方へ近寄せる。引っ張る。<br>⇔押す<br>「押しても―・いてもびくともしない」「地曳き網を―・く」（イ）装置や道具の一部分を，自分の近くへ寄せる。「サイド-ブレーキを―・く」「ひもを―・くと明かりがつく」「引き金を―・く」（ウ）引き抜く。「大根を―・く」「お前の山の小松―・き遊ぶ/源氏（初音）」<br>（２）人・動物や物を離れないようにつないだりして，自分が先に立ち，ともに移動する。引っ張る。（ア）車両などを引っ張って進む。《引・牽・曳》「荷車を―・く」「たくさんの貨車を―・いた機関車」「犬に橇(ソリ)を―・かせる」（イ）動物などをついて来させる。《引・曳》「馬を―・いて村へ帰る」<br>（３）無理について来させて，ある場所に移動させる。《引・曳》「屠所に―・かれる羊」<br>（４）地面をこすって進むようにする。引きずる。《引・曳》「裾(スソ)を―・く」<br>（５）自分の体の中に入れる。「かぜを―・く」<br>（６）人を誘い寄せる。（ア）呼びこむ。誘いこむ。《引》「店先で客を―・く」（イ）他人の注意・心をこちらに向けさせる。《引・惹》「人目を―・くような服」「同情を―・く」「美貌に―・かれる」「気を―・く」「人柄に―・かれる」<br>（７）線状の施設を作って，自分の方へ導き入れる。「用水路を作って水を―・く」「水道を―・く」「電話を―・く」<br>（１０）長く続ける。「声を長く―・く」<br>（１２）辞書・索引などを参照する。《引》「辞書を―・いて調べる」「電話帳を―・いて番号を調べる」<br>（２０）贔屓(ヒイキ)にする。「この弟の左の大臣を院とともに―・き給ひて/今鏡（藤波中）」<br>□二□（自動詞）<br>（１）後ろにさがる。退却する。また，やり始めたことを途中でやめる。《引・退》「進むことも―・くこともできない」「言いだしたらあとには―・かない」<br>（４）十分な程度にあったものがなくなる。《引・退》<br>⇔出る<br>「潮が―・く」「汗が―・く」「顔から血の気が―・く」「やっと熱が―・いた」「腫れが―・く」<br>[可能] ひける<br>■二■ （動カ下二）<br>⇒ひける<br>[慣用] あとを―・糸を―・尾を―・杖(ツエ)を―・手薬煉(テグスネ)を―・手を―・弓を―・我が田へ水を―/鼠(ネズミ)に引かれそう<br>]==])), {
    [==[物に手をかけて近くへ寄せる。《引》]==],
    [==[（ア）物に手をかけて力を入れ，全体を自分の方へ近寄せる。引っ張る。]==],
    [==[「押しても―・いてもびくともしない」「地曳き網を―・く」（イ）装置や道具の一部分を，自分の近くへ寄せる。「サイド-ブレーキを―・く」「ひもを―・くと明かりがつく」「引き金を―・く」（ウ）引き抜く。]==],
    [==[人・動物や物を離れないようにつないだりして，自分が先に立ち，ともに移動する。引っ張る。（ア）車両などを引っ張って進む。《引・牽・曳》「荷車を―・く」「たくさんの貨車を―・いた機関車」「犬に橇(ソリ)を―・かせる」（イ）動物などをついて来させる。《引・曳》]==],
    [==[無理について来させて，ある場所に移動させる。《引・曳》]==],
    [==[地面をこすって進むようにする。引きずる。《引・曳》]==],
    [==[自分の体の中に入れる。]==],
    [==[人を誘い寄せる。（ア）呼びこむ。誘いこむ。《引》「店先で客を―・く」（イ）他人の注意・心をこちらに向けさせる。《引・惹》「人目を―・くような服」「同情を―・く」]==],
    [==[線状の施設を作って，自分の方へ導き入れる。]==],
    [==[（１０）長く続ける。]==],
    [==[（１２）辞書・索引などを参照する。《引》]==],
    [==[（２０）贔屓(ヒイキ)にする。]==],
    [==[後ろにさがる。退却する。また，やり始めたことを途中でやめる。《引・退》]==],
    [==[十分な程度にあったものがなくなる。《引・退》]==],
}, "sense numbers, labels, quotes and notes of a monolingual entry")

helper.eq(Cleanup.lines(broken([==[（１）三省堂の例。(三省堂 第七版)「引用」「二つ」<br>（２）〈古〉意味がある。―する／ことを指す。<br>① 丸数字の定義。<br>[表記] 引く<br>「ひく」に同じ。<br>shortline]==])), {
    [==[三省堂の例。]==],
    [==[意味がある。ことを指す。]==],
    [==[丸数字の定義。]==],
}, "dictionary names, brackets and circled numbers")

helper.eq(Cleanup.lines({ "[0]", "◆ no sentence" }), { "◆ no sentence" }, "pitch markers are dropped, lines without a full stop are the last resort")
helper.eq(Cleanup.lines({ "[0]", "[1] [2]" }), {}, "nothing left")
helper.eq(Cleanup.lines({ "a b c d", "same。", "same。" }), { "same。" }, "duplicates")
helper.eq(Cleanup.lines({ "first。", "second。", "first。" }), { "second。", "first。" }, "a duplicate keeps its last place")
helper.eq(Cleanup.lines({ "（４）四番目の意味。", "(１)最初。", "①丸。", "（１０）二桁。" }), { "四番目の意味。", "最初。", "丸。", "（１０）二桁。" }, "sense numbers")
helper.eq(Cleanup.lines({ "意味。「一」「二」「三」「四」" }), { "意味。「一」" }, "three quotes at the end")
helper.eq(Cleanup.lines({ "" }), {}, "an empty text")

local jitendex = { type = "structured-content", content = { tag = "div", data = { content = "sense-group" }, content = {
    { tag = "span", data = { class = "tag", content = "part-of-speech-info" }, content = "noun" },
    { tag = "div", data = { content = "sense" }, content = {
        { tag = "ul", data = { content = "glossary" }, content = { { tag = "li", content = "unreliable" }, { tag = "li", content = "uncertain" } } },
        { tag = "div", data = { content = "extra-info" }, content = { tag = "div", content = "The result is still in doubt." } },
    } },
    { tag = "div", data = { content = "forms" }, content = { tag = "span", content = "spelling variants" } },
    { tag = "div", data = { content = "attribution" }, content = "JMdict | Tatoeba" },
} } }
helper.eq(Cleanup.lines({ jitendex }), { "unreliable", "uncertain" }, "tags, examples, forms and attribution of structured content are left out")

local ruby = { type = "structured-content", content = { tag = "div", content = {
    "結果は", { tag = "ruby", content = { "不確", { tag = "rt", content = "ふたし" }, "か" } }, "である。",
} } }
helper.eq(Cleanup.lines({ ruby }), { "結果は不確かである。" }, "ruby readings are left out")
