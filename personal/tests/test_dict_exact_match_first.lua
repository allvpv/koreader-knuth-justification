-- Unit tests for personal/patches/2-dict-exact-match-first.lua

local mock_results = {}
local MockReaderDictionary = {
    startSdcv = function()
        return mock_results
    end,
}

package.loaded["apps/reader/modules/readerdictionary"] = MockReaderDictionary
package.loaded["util"] = {
    trim = function(s)
        local from = s:match("^%s*()")
        return from > #s and "" or s:match(".*%S", from)
    end,
    stringLower = function(s)
        return s and s:lower()
    end,
    arrayAppend = function(t1, t2)
        for i = 1, #t2 do
            t1[#t1 + 1] = t2[i]
        end
    end,
}

assert(loadfile("personal/patches/2-dict-exact-match-first.lua"))()

-- 1. Exact headword match moves ahead of .syn inflection match within each dictionary
mock_results = {
    { dict = "ODE", word = "tantalize" },
    { dict = "ODE", word = "tantalizing" },
    { dict = "PL",  word = "tantalize" },
    { dict = "PL",  word = "tantalizing" },
    { dict = "SOED", word = "tantalizing" },
    lookup_cancelled = true,
}
local r = MockReaderDictionary:startSdcv("tantalizing")
assert(r[1].dict == "ODE"  and r[1].word == "tantalizing")
assert(r[2].dict == "ODE"  and r[2].word == "tantalize")
assert(r[3].dict == "PL"   and r[3].word == "tantalizing")
assert(r[4].dict == "PL"   and r[4].word == "tantalize")
assert(r[5].dict == "SOED" and r[5].word == "tantalizing")
assert(r.lookup_cancelled == true)

-- 2. Exact case-sensitive match beats case-insensitive match, which beats synonym
mock_results = {
    { dict = "ODE", word = "polishing" },
    { dict = "ODE", word = "polish" },
    { dict = "ODE", word = "Polish" },
}
r = MockReaderDictionary:startSdcv("Polish")
assert(r[1].word == "Polish" and r[2].word == "polish" and r[3].word == "polishing")

-- 3. Sentence-start capitalized word matches lowercase headword (and trims spaces)
mock_results = {
    { dict = "ODE", word = "tantalize" },
    { dict = "ODE", word = "tantalizing " },
}
r = MockReaderDictionary:startSdcv("Tantalizing")
assert(r[1].word == "tantalizing " and r[2].word == "tantalize")

-- 4. Relative order preserved for multiple homographs
mock_results = {
    { dict = "ODE", word = "bank", id = 1 },
    { dict = "ODE", word = "bank", id = 2 },
    { dict = "ODE", word = "banking", id = 3 },
}
r = MockReaderDictionary:startSdcv("bank")
assert(r[1].id == 1 and r[2].id == 2 and r[3].id == 3)

-- 5. Nil headword and no_result sentinel handled safely
mock_results = {
    { dict = "ODE", word = nil },
    { dict = "ODE", word = "test" },
}
r = MockReaderDictionary:startSdcv("test")
assert(r[1].word == "test" and r[2].word == nil)

mock_results = { { dict = "Not available", word = "xyz", no_result = true } }
r = MockReaderDictionary:startSdcv("xyz")
assert(r[1].no_result == true)

print("test_dict_exact_match_first: OK")
