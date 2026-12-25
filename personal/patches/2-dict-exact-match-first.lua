--[[--
Prioritize exact headword matches over synonym/inflection matches within each
dictionary in KOReader (workaround for Dushistov/sdcv#89, where sdcv orders
headword + .syn hits alphabetically, e.g. "tantalize" before "tantalizing").

Install: copy into `koreader/patches/2-dict-exact-match-first.lua` and restart KOReader.
--]]--

local ReaderDictionary = require("apps/reader/modules/readerdictionary")
local util = require("util")

local orig_startSdcv = ReaderDictionary.startSdcv

function ReaderDictionary:startSdcv(word, dict_names, fuzzy_search)
    local results = orig_startSdcv(self, word, dict_names, fuzzy_search)
    if not results or #results <= 1 or results[1].no_result or not word or word == "" then
        return results
    end

    local lower_word = util.stringLower(word)
    local i = 1
    while i <= #results do
        local dict = results[i].dict
        local exact, ci, other = {}, {}, {}
        local j = i
        while results[j] and results[j].dict == dict do
            local r = results[j]
            local hw = r.word and util.trim(r.word)
            if hw == word then
                table.insert(exact, r)
            elseif util.stringLower(hw) == lower_word then
                table.insert(ci, r)
            else
                table.insert(other, r)
            end
            j = j + 1
        end
        if #exact > 0 or #ci > 0 then
            util.arrayAppend(exact, ci)
            util.arrayAppend(exact, other)
            for k = 1, #exact do
                results[i + k - 1] = exact[k]
            end
        end
        i = j
    end

    return results
end
