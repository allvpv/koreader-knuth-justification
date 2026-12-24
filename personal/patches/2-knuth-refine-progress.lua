-- Personal KOReader user patch: add a 3rd glued segment to the top-left
-- CREngine progress bar tracking Knuth page-level refinement passes
-- (which emit OnFormatProgress values 101..300 from our patched libkoreader-cre.so).
--
-- Greedy mode (and cache saves) keep the exact stock 2-segment bar.

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local ProgressWidget = require("ui/widget/progresswidget")
local ReaderRolling = require("apps/reader/modules/readerrolling")
local Size = require("ui/size")
local logger = require("logger")
local time = require("ui/time")

local Screen = Device.screen

local ENGINE_PROGRESS_INITIAL_DELAY = time.s(2)
local ENGINE_PROGRESS_UPDATE_DELAY = time.ms(500)

local function isKnuthMode(self)
    local doc = self and self.ui and self.ui.document
    local cre_doc = doc and doc._document
    if cre_doc and cre_doc.getIntProperty then
        local ok, mode = pcall(cre_doc.getIntProperty, cre_doc, "crengine.style.line.breaking.mode")
        if ok and mode == 1 then
            return true
        end
    end
    return false
end

local orig_handleEngineCallback = ReaderRolling.handleEngineCallback

function ReaderRolling:handleEngineCallback(ev, ...)
    local argc = select("#", ...)
    local arg = argc > 0 and select(1, ...)

    if ev == "OnLoadFileStart" then
        self._knuth_progress_3seg = isKnuthMode(self)
        self:showEngineProgress(0)
    elseif ev == "OnLoadFileProgress" then
        local segs = self._knuth_progress_3seg and 3 or 2
        self:showEngineProgress((arg / 100) / segs)
    elseif ev == "OnNodeStylesUpdateStart" then
        self._knuth_progress_3seg = isKnuthMode(self)
        self:showEngineProgress(0)
    elseif ev == "OnNodeStylesUpdateProgress" then
        local segs = self._knuth_progress_3seg and 3 or 2
        self:showEngineProgress((arg / 100) / segs)
    elseif ev == "OnFormatStart" then
        if isKnuthMode(self) then
            self._knuth_progress_3seg = true
        end
        local segs = self._knuth_progress_3seg and 3 or 2
        self:showEngineProgress(1 / segs)
    elseif ev == "OnFormatProgress" then
        if type(arg) == "number" and arg > 100 then
            -- Knuth page-level refinement passes:
            --   101..200 = refinement pass 1 (first half of 3rd segment)
            --   201..300 = refinement pass 2 (second half of 3rd segment)
            self._knuth_progress_3seg = true
            local refine_frac = (arg - 101) / 199
            if refine_frac < 0 then
                refine_frac = 0
            elseif refine_frac > 1 then
                refine_frac = 1
            end
            local force_now = (arg == 101 or arg == 200 or arg == 300)
            self:showEngineProgress((2 + refine_frac) / 3, force_now)
        else
            if isKnuthMode(self) then
                self._knuth_progress_3seg = true
            end
            local segs = self._knuth_progress_3seg and 3 or 2
            self:showEngineProgress((1 + (arg or 0) / 100) / segs)
        end
    elseif ev == "OnSaveCacheFileStart" then
        self._knuth_progress_3seg = false
        self:showEngineProgress(1)
    elseif ev == "OnSaveCacheFileProgress" then
        self._knuth_progress_3seg = false
        self:showEngineProgress(1 - (arg or 0) * (1 / 100))
    elseif ev == "OnDocumentReady" or ev == "OnSaveCacheFileEnd" then
        self._knuth_progress_3seg = false
        self:showEngineProgress()
    elseif ev == "OnLoadFileError" then
        logger.warn("Cre error loading file:", arg)
    elseif orig_handleEngineCallback then
        return orig_handleEngineCallback(self, ev, ...)
    end
end

function ReaderRolling:showEngineProgress(percent, force_now)
    if G_reader_settings and G_reader_settings:isFalse("cre_show_progress") then
        return
    end

    if percent then
        local now = time.now()
        if self.engine_progress_update_not_before and now < self.engine_progress_update_not_before then
            if not (force_now and self.engine_progress_widget) then
                return
            end
        end
        if not self.engine_progress_update_not_before then
            -- Start showing the progress widget only if load or re-rendering
            -- has not yet finished after 2 seconds.
            self.engine_progress_update_not_before = now + ENGINE_PROGRESS_INITIAL_DELAY
            return
        end

        local x = 0
        local y = Size.margin.small
        if self.ui and self.ui.document and self.ui.document.been_rendered and self.current_header_height then
            y = y + self.current_header_height
        end

        local segs = self._knuth_progress_3seg and 3 or 2
        local bordersize = ProgressWidget.bordersize or Screen:scaleBySize(1)
        local w2 = math.floor(Screen:getWidth() * (1 / 3))
        local seg_w = math.floor((w2 - 2 * bordersize) / 2)
        local w = segs == 3 and (seg_w * 3 + 2 * bordersize) or w2
        local h = Size.line.progress

        if self.engine_progress_widget and self._engine_progress_widget_segs == segs then
            self.engine_progress_widget:setPercentage(percent)
        else
            self.engine_progress_widget = ProgressWidget:new{
                width = w,
                height = h,
                bordersize = bordersize,
                fillcolor = Blitbuffer.COLOR_BLACK, -- pure B&W for refreshFast
                percentage = percent,
                margin_h = 0,
                margin_v = 0,
                radius = 0,
                tick_width = Screen:scaleBySize(1),
                ticks = segs == 3 and {1, 2, 3} or {1, 2},
                last = segs,
            }
            self._engine_progress_widget_segs = segs
        end

        self.engine_progress_widget:paintTo(Screen.bb, x, y)
        Screen:refreshFast(x, y, w, h)
        self.engine_progress_update_not_before = now + ENGINE_PROGRESS_UPDATE_DELAY
    else
        self.engine_progress_widget = nil
        self._engine_progress_widget_segs = nil
        self._knuth_progress_3seg = nil
        self.engine_progress_update_not_before = nil
    end
end
