-- Invoked by test_high_res_exports.py; all writes stay in its temporary install.
local dataFiles, fixture = assert(arg[1]), assert(arg[2])
package.path = dataFiles .. "/MWSE/mods/?.lua;" .. dataFiles .. "/MWSE/mods/?/init.lua;"
    .. dataFiles .. "/MWSE/core/lib/?.lua;" .. package.path
lfs = require("lfs")
local native = assert(package.loadlib(dataFiles .. "/MWSE/lib/imagelib.dll", "luaopen_imagelib"))()
include = function() return native end
local messages, events, queue = {}, {}, {}
local config = {
    mcm = { maxSavedPaintings = 2, savedPaintingSize = 80 },
    canvases = {
        portrait = { frameSize = "portrait", canvasTexture = "mask.png", textureWidth = 4, textureHeight = 4 },
        rotated = { frameSize = "portrait", canvasTexture = "mask_rgb.dds", baseRotation = 90, textureWidth = 4, textureHeight = 4 },
    },
    frameSizes = { portrait = { aspectRatio = 0.8 } },
    artStyles = { Exports = {}, Retention = {}, Capture = {} },
}
local logger = setmetatable({}, { __index = function() return function() end end })
package.preload["mer.joyOfPainting.config"] = function() return config end
package.preload["mer.joyOfPainting.common"] = function()
    return {
        createLogger = function() return logger end,
        getCanvasTexture = function(name) return "Data Files/Textures/jop/" .. name end,
    }
end
for _, name in ipairs({"mer.joyOfPainting.items.Painting", "mer.joyOfPainting.services.UIHelper", "CraftingFramework"}) do
    package.preload[name] = function() return {} end
end
event = { register = function(name, fn) events[name] = fn end }
timer = { frame = { delayOneFrame = function(fn) queue[#queue + 1] = fn end } }
tes3 = {
    installDirectory = fixture, player = { object = { name = "Test Artist" } },
    messageBox = function(format, ...) messages[#messages + 1] = string.format(format, ...) end,
}
local function read(path)
    local f = assert(io.open(path, "rb")); local data = f:read("*a"); f:close(); return data
end
local function write(path, data)
    local f = assert(io.open(path, "wb")); assert(f:write(data)); assert(f:close())
end
local Cache = require("mer.joyOfPainting.services.HighResCache")
local function capture(name, style)
    local scratch = Cache.prepareCapture()
    write(scratch, read(fixture .. "/master.png"))
    assert(Cache.store(scratch, name .. ".dds", style))
end
local function has(name, style) return Cache.find(name .. ".dds", style) ~= nil end
local function count(style)
    local n = 0
    for name in lfs.dir(fixture .. "/Data Files/Textures/jop/saved/" .. style) do
        if name:match("%.png$") then n = n + 1 end
    end
    return n
end

-- Addition order differs from creation order. Same-second additions and module
-- reloads must still retain the most recently added sketch, not newest painting.
capture("older", "Retention")
capture("newer", "Retention")
assert(Cache.markSketchbookAddition("newer.dds", "Retention", 100))
package.loaded["mer.joyOfPainting.services.HighResCache"] = nil
Cache = require("mer.joyOfPainting.services.HighResCache")
assert(Cache.markSketchbookAddition("older.dds", nil, 100))
capture("next", "Retention")
assert(has("older", "Retention") and has("next", "Retention") and not has("newer", "Retention"))
capture("last", "Retention")
assert(has("older", "Retention") and has("last", "Retention") and not has("next", "Retention"))
assert(count("Retention") == 2)
config.mcm.maxSavedPaintings = 1
assert(Cache.trim())
assert(has("older", "Retention") and not has("last", "Retention"))
capture("replacement", "Retention")
assert(has("replacement", "Retention") and not has("older", "Retention"))
assert(Cache.markSketchbookAddition("older.dds", "Retention", 200))
assert(not has("older", "Retention"))
assert(count("Retention") == 1)
config.mcm.maxSavedPaintings = 2
print("PASS: addition priority, ordinary-first eviction, reload, re-add, full-book eviction, reduced limit")

-- Numbered legacy files count towards the budget but cannot be assigned to a
-- painting by guesswork. Unrelated manually named files are left alone.
local legacy = fixture .. "/Data Files/Textures/jop/saved/Legacy/"
assert(lfs.mkdir(legacy))
write(legacy .. "1.png", read(fixture .. "/master.png")); lfs.touch(legacy .. "1.png", 1, 1)
write(legacy .. "2.png", read(fixture .. "/master.png")); lfs.touch(legacy .. "2.png", 2, 2)
write(legacy .. "personal.png", "leave alone")
assert(not Cache.find("unmatched.dds", "Legacy"))
capture("tracked", "Legacy")
assert(not lfs.attributes(legacy .. "1.png") and lfs.attributes(legacy .. "2.png"))
assert(read(legacy .. "personal.png") == "leave alone")
assert(Cache.markSketchbookAddition("tracked.dds", "Legacy", 300))
write(legacy .. "tracked.dds.png.json", "{broken")
capture("fresh", "Legacy") -- damaged sidecar degrades priority, never identity
assert(has("fresh", "Legacy"))
print("PASS: legacy budget, safe identity, manual files and damaged metadata")

-- Exercise the actual image pipeline: low-res DDS/icon must be made before
-- the high-res scratch image moves into the bounded cache.
local ImageBuilder = require("mer.joyOfPainting.services.Image.ImageBuilder")
local finished = false
ImageBuilder:new{
    screenshotPath = fixture .. "/capture.png",
    canvasConfig = config.canvases.portrait,
    paintingTexture = "captured.dds", artStyleId = "Capture",
    paintingPath = fixture .. "/Data Files/Textures/jop/p/captured.dds",
    iconPath = fixture .. "/icon.dds", iconSize = 32, iconBorder = 3,
}:start():createWallpaper():createPaintingTexture():createIcon():cacheHighResolution():finish():build(function()
    finished = true
end)
assert(finished and has("captured", "Capture"))
assert(not lfs.attributes(Cache.getCapturePath()))
assert(lfs.attributes(fixture .. "/Data Files/Textures/jop/p/captured.dds"))
assert(lfs.attributes(fixture .. "/icon.dds"))
-- An inability to retain the original must still finish the gameplay step.
local Image = require("mer.joyOfPainting.services.Image.Image")
local scratch = Cache.prepareCapture()
write(scratch, read(fixture .. "/master.png"))
local realRename = os.rename
os.rename = function() return nil, "simulated rename failure" end
local continued = false
Image:new{ savedPaintingPath = scratch, paintingTexture = "failed.dds", artStyleId = "Capture" }
    :cacheHighResolution(function() continued = true end)
os.rename = realRename
assert(continued and not lfs.attributes(scratch))
print("PASS: native capture DDS/icon pipeline, bounded scratch and cache-failure continuation")

-- Failed deletion must not admit another large PNG beyond the configured cap.
config.mcm.maxSavedPaintings = 1
scratch = Cache.prepareCapture()
write(scratch, read(fixture .. "/master.png"))
local realRemove = os.remove
os.remove = function(path)
    if path == Cache.find("captured.dds", "Capture") then return nil, "simulated delete failure", 13 end
    return realRemove(path)
end
continued = false
Image:new{ savedPaintingPath = scratch, paintingTexture = "blocked.dds", artStyleId = "Capture" }
    :cacheHighResolution(function() continued = true end)
os.remove = realRemove
assert(continued and has("captured", "Capture") and not has("blocked", "Capture"))
assert(count("Capture") == 1 and not lfs.attributes(scratch))
-- A sidecar write failure loses priority only, never painting identity or cap.
scratch = Cache.prepareCapture()
write(scratch, read(fixture .. "/master.png"))
local realOpen = io.open
io.open = function(path, mode)
    if path:match("%.json$") and mode == "wb" then return nil, "simulated metadata write failure" end
    return realOpen(path, mode)
end
local stored = Cache.store(scratch, "metadata-failed.dds", "Capture")
io.open = realOpen
assert(not stored and has("metadata-failed", "Capture") and count("Capture") == 1)
assert(not has("captured", "Capture"))
print("PASS: eviction failure respects cap; metadata failure preserves safe image identity")

-- Actual export code, native resampling/masking and a mixed-resolution book.
config.mcm.maxSavedPaintings = 4
capture("high", "Exports")
capture("corrupt", "Exports")
write(Cache.find("corrupt.dds", "Exports"), "not an image")
local S = require("mer.joyOfPainting.items.Sketchbook")
local function upvalue(fn, name)
    for i = 1, 100 do
        local key, value = debug.getupvalue(fn, i)
        if key == name then return value end
        if not key then break end
    end
    error("Missing callback " .. name)
end
local exportPNG = upvalue(S.createSketchMenu, "exportSketchPNG")
local function sketch(name, canvas)
    return { data = { paintingTexture = name .. ".dds", canvasId = canvas or "portrait",
        artStyle = "Exports", paintingName = name, location = { cellName = "Fixture" } } }
end
exportPNG(sketch("high"), 1)
assert(messages[#messages]:find("(high resolution)", 1, true))
exportPNG(sketch("small"), 2)
assert(messages[#messages]:find("(standard resolution)", 1, true))
exportPNG(sketch("corrupt"), 3)
assert(messages[#messages]:find("(standard resolution)", 1, true))
exportPNG(sketch("high", "rotated"), 4)
assert(messages[#messages]:find("(high resolution)", 1, true))
local book = setmetatable({ item = { name = "Mixed Book" },
    data = { sketches = { sketch("high"), sketch("small"), sketch("corrupt") } } }, S)
book:exportHTML(fixture .. "/exports")
while #queue > 0 do table.remove(queue, 1)() end
assert(messages[#messages]:find("1 high-res, 2 standard", 1, true), messages[#messages])
-- Actual add/remove routes update retention once on addition; removing a page
-- does not erase the shared cache history used by other books/saves.
local paintingModule = package.loaded["mer.joyOfPainting.items.Painting"]
paintingModule.new = function(_, args)
    return { item = args.item, dataHolder = args.itemData, isSketch = function() return true end }
end
package.loaded.CraftingFramework.CarryableContainer = { removeItem = function() end }
tes3.playSound = function() end
local added = setmetatable({ data = { sketches = {} }, currentSketchIndex = 0 }, S)
added:addSketch{ item = { id = "high.dds" },
    itemData = { data = { joyOfPainting = sketch("high").data } }, showMenu = false }
assert(added.data.sketches[1].addedAt)
local metadata = require("dkjson").decode(read(Cache.find("high.dds", "Exports") .. ".json"))
assert(metadata.addedAt == added.data.sketches[1].addedAt and metadata.addedOrder)
print("PASS: high-res/standard/corrupt export selection, mask rotation and sketchbook addition")
print("FIXTURE_ROOT=" .. fixture)
