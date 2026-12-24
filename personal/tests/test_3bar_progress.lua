-- Unit tests for personal/patches/2-knuth-refine-progress.lua

local now_us = 0
local paints = {}
local refreshes = {}
local mock_mode = 0

package.loaded["ffi/blitbuffer"] = { COLOR_BLACK = 0 }
package.loaded["device"] = {
    screen = {
        bb = {},
        getWidth = function() return 1236 end,
        scaleBySize = function(_, n) return n * 2 end, -- PW5 300 DPI
        refreshFast = function(_, x, y, w, h)
            table.insert(refreshes, { x = x, y = y, w = w, h = h })
        end,
    },
}
package.loaded["ui/size"] = {
    margin = { small = 10 },
    line = { progress = 14 },
}
package.loaded["logger"] = { warn = function() end }
package.loaded["ui/time"] = {
    s = function(v) return v * 1000000 end,
    ms = function(v) return v * 1000 end,
    now = function() return now_us end,
}
package.loaded["ui/widget/progresswidget"] = {
    bordersize = 2,
    new = function(_, o)
        o.setPercentage = function(self, p) self.percentage = p end
        o.paintTo = function(self, _, x, y)
            table.insert(paints, {
                x = x, y = y, w = self.width, h = self.height,
                last = self.last, ticks = self.ticks, pct = self.percentage,
            })
        end
        return o
    end,
}

local ReaderRolling = {}
function ReaderRolling:handleEngineCallback() end
package.loaded["apps/reader/modules/readerrolling"] = ReaderRolling

assert(loadfile("personal/patches/2-knuth-refine-progress.lua"))()

local function make_rr()
    return setmetatable({
        ui = {
            document = {
                been_rendered = false,
                _document = {
                    getIntProperty = function(_, prop)
                        if prop == "crengine.style.line.breaking.mode" then
                            return mock_mode
                        end
                    end,
                },
            },
        },
    }, { __index = ReaderRolling })
end

-- 1. Greedy mode keeps stock 2-segment bar (w = 412, last = 2)
paints, refreshes = {}, {}
mock_mode = 0
now_us = 0
local rr = make_rr()
rr:handleEngineCallback("OnLoadFileStart")
now_us = 1000000
rr:handleEngineCallback("OnLoadFileProgress", 50)
assert(#paints == 0)
now_us = 2500000
rr:handleEngineCallback("OnFormatStart")
assert(#paints == 1 and paints[1].last == 2 and paints[1].w == 412 and math.abs(paints[1].pct - 0.5) < 1e-6)
now_us = 3100000
rr:handleEngineCallback("OnFormatProgress", 80)
assert(#paints == 2 and paints[2].last == 2 and math.abs(paints[2].pct - 0.9) < 1e-6)
rr:handleEngineCallback("OnDocumentReady")
assert(rr.engine_progress_widget == nil and rr._knuth_progress_3seg == nil)

-- 2. Knuth mode -> 3 equal segments (w = 616, ticks = {1,2,3}, last = 3)
paints, refreshes = {}, {}
mock_mode = 1
now_us = 0
rr = make_rr()
rr:handleEngineCallback("OnNodeStylesUpdateStart")
now_us = 2100000
rr:handleEngineCallback("OnNodeStylesUpdateProgress", 60)
assert(#paints == 1 and paints[1].last == 3 and paints[1].w == 616 and math.abs(paints[1].pct - 0.2) < 1e-6)
now_us = 2700000
rr:handleEngineCallback("OnFormatProgress", 50)
assert(#paints == 2 and math.abs(paints[2].pct - 0.5) < 1e-6)
now_us = 2800000
rr:handleEngineCallback("OnFormatProgress", 101)
assert(#paints == 3 and math.abs(paints[3].pct - (2 / 3)) < 1e-6)
now_us = 3400000
rr:handleEngineCallback("OnFormatProgress", 200)
assert(#paints == 4 and math.abs(paints[4].pct - (2 + 99 / 199) / 3) < 1e-6)
now_us = 3500000
rr:handleEngineCallback("OnFormatProgress", 300)
assert(#paints == 5 and math.abs(paints[5].pct - 1.0) < 1e-6)
rr:handleEngineCallback("OnDocumentReady")
assert(rr.engine_progress_widget == nil)

-- 3. Dynamic upgrade from 2-segment load to 3-segment Knuth preserves exact Box 1 pixel alignment
paints, refreshes = {}, {}
mock_mode = 0
now_us = 0
rr = make_rr()
rr:handleEngineCallback("OnLoadFileStart")
now_us = 2200000
rr:handleEngineCallback("OnLoadFileProgress", 100)
assert(#paints == 1 and paints[1].last == 2 and paints[1].w == 412)
mock_mode = 1
now_us = 2800000
rr:handleEngineCallback("OnFormatStart")
assert(#paints == 2 and paints[2].last == 3 and paints[2].w == 616 and math.abs(paints[2].pct - (1 / 3)) < 1e-6)
assert(math.ceil((412 - 4) * 0.5) == math.ceil((616 - 4) * (1 / 3)))

-- 4. Cache save resets to stock 2-segment bar unfilling 1 -> 0
paints, refreshes = {}, {}
rr:handleEngineCallback("OnSaveCacheFileStart")
now_us = 5000000
rr:handleEngineCallback("OnSaveCacheFileProgress", 40)
assert(#paints == 1 and paints[1].last == 2 and paints[1].w == 412 and math.abs(paints[1].pct - 0.6) < 1e-6)
rr:handleEngineCallback("OnSaveCacheFileEnd")
assert(rr.engine_progress_widget == nil)

print("personal 3-bar progress tests passed")
