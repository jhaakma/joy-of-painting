-- The existing per-style saved-image limit also covers sketchbook originals.
-- Unique filenames establish identity; small sidecars only describe retention.
local config = require("mer.joyOfPainting.config")
local common = require("mer.joyOfPainting.common")
local logger = common.createLogger("HighResCache")
local lfs = require("lfs")
local json = json or require("dkjson")
local Cache = {}

local function safeName(name)
    return type(name) == "string" and name ~= "" and name ~= "." and name ~= ".."
        and not name:find('[\\/:*?"<>|%c]') and not name:find("..", 1, true)
end

local function root()
    return tes3.installDirectory .. "\\Data Files\\Textures\\jop\\saved"
end

local function folder(style)
    assert(safeName(style), "Invalid high-resolution cache style")
    return root() .. "\\" .. style
end

local function limit()
    local value = tonumber(config.mcm.maxSavedPaintings) or 20
    if value ~= value or value == math.huge then value = 20 end
    return math.max(1, math.floor(value))
end

local function ensureDirectory(path)
    if not lfs.attributes(path, "mode") then assert(lfs.mkdir(path)) end
    assert(lfs.attributes(path, "mode") == "directory", "Cache path is not a directory")
end

local function readMetadata(path)
    local file = io.open(path .. ".json", "rb")
    if not file then return {} end
    local data = file:read("*a")
    file:close()
    if not data then return {} end
    local ok, value = pcall(json.decode, data)
    return ok and type(value) == "table" and value.version == 1 and value or {}
end

local function writeMetadata(path, value)
    local data, encodeError = json.encode(value)
    assert(data, encodeError)
    local file = assert(io.open(path .. ".json", "wb"))
    local wrote, writeError = file:write(data)
    local closed, closeError = file:close()
    assert(wrote and closed, writeError or closeError or "Cannot save cache metadata")
end

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function scan(style)
    local entries, newestOrder = {}, 0
    local directory = folder(style)
    if lfs.attributes(directory, "mode") ~= "directory" then return entries, newestOrder end
    for name in lfs.dir(directory) do
        local lower = name:lower()
        -- Keep old numbered originals within the same budget. Leave unrelated
        -- manually named files alone; they are not managed by this cache.
        if lower:match("^%d+%.png$") or lower:match("%.dds%.png$") or lower:match("%.png%.png$") then
            local path = directory .. "\\" .. name
            local attr = lfs.attributes(path)
            if attr and attr.mode == "file" then
                local metadata = readMetadata(path)
                if metadata.texture ~= name:sub(1, -5) then metadata = {} end
                local createdOrder = finite(metadata.createdOrder) and metadata.createdOrder or 0
                local addedOrder = finite(metadata.addedOrder) and metadata.addedOrder or nil
                newestOrder = math.max(newestOrder, createdOrder, addedOrder or 0)
                entries[#entries + 1] = {
                    path = path, metadata = metadata, addedOrder = addedOrder,
                    createdOrder = createdOrder, modified = attr.modification,
                }
            end
        end
    end
    table.sort(entries, function(a, b)
        if (a.addedOrder ~= nil) ~= (b.addedOrder ~= nil) then return a.addedOrder == nil end
        if a.addedOrder and a.addedOrder ~= b.addedOrder then return a.addedOrder < b.addedOrder end
        -- Numbered legacy files precede newly tracked captures.
        if a.createdOrder ~= b.createdOrder then return a.createdOrder < b.createdOrder end
        if a.modified ~= b.modified then return a.modified < b.modified end
        return a.path < b.path
    end)
    return entries, newestOrder
end

local function evict(entry)
    assert(os.remove(entry.path))
    local ok, err, code = os.remove(entry.path .. ".json")
    if not ok and code ~= 2 then logger:warn("Cannot remove cache metadata: %s", tostring(err)) end
end

function Cache.getCapturePath()
    return root() .. "\\Capture.tmp.png"
end

function Cache.prepareCapture()
    ensureDirectory(root())
    -- Only one capture pipeline owns this fixed scratch file at a time.
    local path = Cache.getCapturePath()
    if lfs.attributes(path) then assert(os.remove(path)) end
    return path
end

local function find(texture, style)
    if not safeName(texture) then return nil end
    if style ~= nil then
        if not safeName(style) then return nil end
        local path = folder(style) .. "\\" .. texture .. ".png"
        if lfs.attributes(path, "mode") == "file" then return path, style end
        return nil
    end
    if lfs.attributes(root(), "mode") ~= "directory" then return nil end
    for candidate in lfs.dir(root()) do
        if safeName(candidate) and lfs.attributes(folder(candidate), "mode") == "directory" then
            local path, foundStyle = find(texture, candidate)
            if path then return path, foundStyle end
        end
    end
end

function Cache.find(texture, style)
    local ok, path, foundStyle = pcall(find, texture, style)
    if not ok then
        logger:warn("High-resolution cache unavailable: %s", tostring(path))
        return nil
    end
    return path, foundStyle
end

-- Called only after the game texture and icon have consumed the scratch image.
-- Evict before moving it so the committed cache never exceeds the limit.
function Cache.store(source, texture, style)
    local ok, err = pcall(function()
        assert(safeName(texture), "Invalid painting texture")
        local directory = folder(style)
        ensureDirectory(root())
        ensureDirectory(directory)
        local destination = directory .. "\\" .. texture .. ".png"
        assert(not lfs.attributes(destination), "High-resolution original already exists")
        assert(lfs.attributes(source, "mode") == "file", "Capture image is missing")
        local entries, newestOrder = scan(style)
        local removeCount = math.max(0, #entries - limit() + 1)
        for i = 1, removeCount do evict(entries[i]) end
        assert(os.rename(source, destination))
        writeMetadata(destination, {
            version = 1, texture = texture, createdAt = os.time(), createdOrder = newestOrder + 1,
        })
    end)
    if not ok then logger:warn("Could not retain high-resolution original: %s", tostring(err)) end
    return ok, err
end

function Cache.markSketchbookAddition(texture, style, addedAt)
    local ok, err = pcall(function()
        local path, foundStyle = Cache.find(texture, style)
        if not path then return end -- An evicted original cannot be recovered.
        local _, newestOrder = scan(foundStyle)
        local metadata = readMetadata(path)
        metadata.version = 1
        metadata.texture = texture
        metadata.addedAt = addedAt or os.time()
        metadata.addedOrder = newestOrder + 1
        writeMetadata(path, metadata)
    end)
    if not ok then logger:warn("Could not prioritise sketchbook original: %s", tostring(err)) end
    return ok
end

function Cache.trim()
    local ok, err = pcall(function()
        if lfs.attributes(root(), "mode") ~= "directory" then return end
        for style in lfs.dir(root()) do
            if safeName(style) and lfs.attributes(folder(style), "mode") == "directory" then
                local entries = scan(style)
                for i = 1, math.max(0, #entries - limit()) do evict(entries[i]) end
            end
        end
    end)
    if not ok then logger:warn("Could not trim high-resolution cache: %s", tostring(err)) end
    return ok
end

return Cache
