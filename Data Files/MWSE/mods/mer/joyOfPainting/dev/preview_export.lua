-- MWSE data/events are stubbed; image conversion and HTML export are production.
local dataFiles = assert(arg[1], "Expected Data Files path"):gsub("\\", "/")
local outputRoot = assert(arg[2], "Expected output directory"):gsub("\\", "/")
local sampleCount = tonumber(arg[3]) or 3
assert(sampleCount >= 1 and sampleCount <= 30, "Sample count must be between 1 and 30")
local lfs = require("lfs")
local loader, loadError = package.loadlib(dataFiles .. "/MWSE/lib/imagelib.dll", "luaopen_imagelib")
assert(loader, "Could not load imagelib: " .. tostring(loadError) .. ". Use a compatible 32-bit LuaJIT.")
local imageLib = loader()
include = function(name)
    assert(name == "imagelib", "Unexpected dependency: " .. tostring(name))
    return imageLib
end
package.path = dataFiles .. "/MWSE/mods/?.lua;" .. dataFiles .. "/MWSE/mods/?/init.lua;"
    .. dataFiles .. "/MWSE/core/lib/?.lua;" .. package.path

local callbacks, queue = {}, {}
local resultPath, completion
local logger = {}
for _, level in ipairs({"debug", "info", "warn", "error"}) do
    logger[level] = function(_, format, ...)
        if level ~= "debug" then print("[" .. level .. "] " .. string.format(format, ...)) end
        if format == "Exported sketchbook: %s (%d missing)" then resultPath = (...) end
    end
end
event = { register = function(name, callback)
    callbacks[name] = callbacks[name] or {}
    table.insert(callbacks[name], callback)
end }
timer = { frame = { delayOneFrame = function(callback) queue[#queue + 1] = callback end } }
tes3 = {
    installDirectory = dataFiles .. "/..",
    player = { object = { name = "Local Preview" } },
    event = { initialized = "initialized" },
    messageBox = function(format, ...)
        completion = string.format(format, ...)
        print(completion)
    end,
}
local config = { canvases = {}, frameSizes = {} }
package.preload["mer.joyOfPainting.common"] = function()
    return {
        createLogger = function() return logger end,
        getCanvasTexture = function(name)
            if lfs.attributes(tes3.installDirectory .. "/Data Files/Textures/" .. name) then
                return "Data Files/Textures/" .. name
            end
            return "Data Files/Textures/jop/" .. name
        end,
    }
end
package.preload["mer.joyOfPainting.config"] = function() return config end
for _, name in ipairs({
    "mer.joyOfPainting.items.Painting", "mer.joyOfPainting.services.UIHelper", "CraftingFramework",
}) do
    package.preload[name] = function() return {} end
end
-- Read the real registrations instead of duplicating canvas dimensions.
package.preload["mer.joyOfPainting"] = function()
    return {
        Frame = {
            registerFrameSize = function(frame)
                config.frameSizes[frame.id] = { aspectRatio = frame.width / frame.height }
            end,
            registerFrame = function() end,
        },
        Painting = { registerCanvas = function(canvas) config.canvases[canvas.canvasId] = canvas end },
    }
end
dofile(dataFiles .. "/MWSE/mods/mer/joyOfPainting/interops/frames.lua")
dofile(dataFiles .. "/MWSE/mods/mer/joyOfPainting/interops/canvas.lua")
for _, callback in ipairs(callbacks.initialized or {}) do callback() end

local textures = {}
for filename in lfs.dir(dataFiles .. "/Textures/jop/p") do
    if filename:lower():match("%.dds$") or filename:lower():match("%.png$") then
        textures[#textures + 1] = filename
    end
end
table.sort(textures)
assert(#textures >= sampleCount, "Not enough installed paintings for the requested sample count")
local variants = {
    { name = "Portrait study", canvasId = "sc_paper plain" },
    { name = "Landscape study", canvasId = "jop_paper_h" },
    { name = "Square study", canvasId = "jop_canvas_square_01" },
}
local Sketchbook = require("mer.joyOfPainting.items.Sketchbook")
local book = setmetatable({
    item = { name = "Sketchbook" },
    data = { sketchbookName = "Studies from Vvardenfell", sketches = {} },
}, Sketchbook)
for i = 1, sampleCount do
    local variant = variants[(i - 1) % #variants + 1]
    book.data.sketches[i] = { data = {
        paintingTexture = textures[i],
        paintingName = variant.name .. " " .. i,
        canvasId = variant.canvasId,
        location = { cellName = "Sample location" },
    } }
    print("Sample: " .. textures[i] .. " / " .. variant.canvasId)
end
book:exportHTML(outputRoot)
local steps = 0
while #queue > 0 do
    steps = steps + 1
    assert(steps <= sampleCount + 2, "Exporter did not complete within the expected callbacks")
    table.remove(queue, 1)()
end
assert(resultPath, completion or "Exporter did not produce a finished HTML document")
local file = assert(io.open(resultPath, "rb"))
local html = file:read("*a")
file:close()
local _, images = html:gsub("<img ", "")
assert(images == sampleCount, "Some sample images failed to export")
assert(html:find("data:font/ttf;base64,", 1, true), "Pelagiad was not embedded")
assert(html:find('id="pelagiad-license"', 1, true), "Font licence was not embedded")
assert(not html:find("--paper-texture", 1, true), "Unexpected paper background image")
assert(html:find("--leather-texture:url", 1, true), "Leather texture was not embedded")
assert(html:find("</body></html>", 1, true), "HTML is incomplete")
print("Verified " .. images .. " artwork images, plain pages, leather cover, embedded font and licence.")
print("Preview metadata is synthetic; artwork comes from installed textures.")
print("PREVIEW_HTML=" .. resultPath)
