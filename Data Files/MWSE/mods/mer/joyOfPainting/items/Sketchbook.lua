local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("Sketchbook")
local Painting = require("mer.joyOfPainting.items.Painting")
local UIHelper = require("mer.joyOfPainting.services.UIHelper")
local CraftingFramework = require("CraftingFramework")
local HighResCache = require("mer.joyOfPainting.services.HighResCache")

---@class JOP.Sketchbook
---@field reference tes3reference
---@field item JOP.tes3itemChildren
---@field dataHolder tes3itemData|tes3reference
---@field data table joyOfPainting data
---@field currentSketchIndex integer
local Sketchbook = {
    classname = "Sketchbook",
}
Sketchbook.__index = Sketchbook

local CONTROL_GAP = 2

local function setControlButtonSpacing(button, leadingGap)
    button.borderAllSides = 0
    button.borderLeft = leadingGap
    button.borderRight = 0
    button.borderTop = 0
    button.borderBottom = 0
    button.paddingLeft = 4
    button.paddingRight = 4
    button.paddingTop = 2
    button.paddingBottom = 2
end

local function createControlRow(parent, id, lastRow)
    local row = parent:createBlock{ id = id }
    row.flowDirection = "left_to_right"
    row.autoHeight = true
    row.widthProportional = 1.0
    row.childAlignY = 0.5
    row.paddingAllSides = 0
    row.borderAllSides = 0
    row.borderBottom = lastRow and 0 or CONTROL_GAP
    return row
end

---@class JOP.Sketchbook.sketch
---@field itemId string id of the item
---@field data table joyOfPainting data


---@class JOP.Sketchbook.data
---@field id string?
---@field reference tes3reference?
---@field item JOP.tes3itemChildren
---@field itemData tes3itemData?

---@param e JOP.Sketchbook.data
function Sketchbook.registerSketchbook(e)
    logger:assert(type(e.id) == "string", "id must be a string")
    e.id = e.id:lower()
    config.sketchbooks[e.id] = table.copy(e, {})
    CraftingFramework.Indicator.register{
        objectId = e.id,
        additionalUI = function(indicator, parent)
            local sketchbook = Sketchbook:new{
                reference = indicator.reference,
                item = indicator.item --[[@as JOP.tes3itemChildren]],
                itemData = indicator.dataHolder --[[@as tes3itemData]]
            }
            if sketchbook then
                sketchbook:doTooltip(parent)
            end
        end
    }
end

---@param id string
---@return boolean
function Sketchbook.isSketchbook(id)
    return config.sketchbooks[id:lower()] ~= nil
end


---@param e JOP.Sketchbook.data
function Sketchbook:new(e)
    assert(e.reference or e.item, "Sketchbook requires either a reference or an item")
    local sketchbook = setmetatable({}, self)
    sketchbook.reference = e.reference
    sketchbook.item = e.item
    if e.reference and not e.item then
        sketchbook.item = e.reference.object --[[@as JOP.tes3itemChildren]]
    end
    sketchbook.dataHolder = (e.itemData ~= nil) and e.itemData or e.reference
    sketchbook.data = setmetatable({}, {
        __index = function(_, k)
            if not (
                sketchbook.dataHolder
                and sketchbook.dataHolder.data
                and sketchbook.dataHolder.data.joyOfPainting
            ) then
                return nil
            end
            return sketchbook.dataHolder.data.joyOfPainting[k]
        end,
        __newindex = function(_, k, v)
            if sketchbook.dataHolder == nil then
                if not sketchbook.reference then
                    logger:debug("sketchbook.item: %s", sketchbook.item)
                    --create itemData
                    sketchbook.dataHolder = tes3.addItemData{
                        to = tes3.player,
                        item = sketchbook.item,
                        updateGUI = true
                    }
                    if not sketchbook.dataHolder then
                        logger:error("Failed to create itemData for sketchbook")
                        return
                    end

                end
            end
            if not sketchbook.dataHolder.data.joyOfPainting then
                sketchbook.dataHolder.data.joyOfPainting = {
                    sketches = {}
                }
                logger:debug("data.joyOfPainting: %s", sketchbook.dataHolder.data.joyOfPainting)
            end
            sketchbook.dataHolder.data.joyOfPainting[k] = v
        end
    })
    logger:debug("Sketches: %s", sketchbook.data.sketches)

    --convert back to array after being json serialised in save file
    if sketchbook.data.sketches then
        for k,v in pairs(sketchbook.data.sketches) do
            if type(k) == "string" and tonumber(k) then
                sketchbook.data.sketches[tonumber(k)] = v
                sketchbook.data.sketches[k] = nil
            end
        end
    end
    local hasSketches = (sketchbook.data.sketches ~= nil)
        and #sketchbook.data.sketches > 0
    sketchbook.currentSketchIndex = hasSketches and 1 or 0
    logger:debug("sketchindex = %s", sketchbook.currentSketchIndex)
    return sketchbook
end

---@param e { item: tes3item|tes3misc, itemData: tes3itemData, showMenu: boolean? }
function Sketchbook:addSketch(e)
    logger:debug("Adding sketch to sketchbook")
    if e.showMenu == nil then
        e.showMenu = true
    end

    local item = e.item
    local itemData = e.itemData
    local painting = Painting:new{
        item = item,
        itemData = itemData,
    }
    if not painting:isSketch() then
        logger:error("Tried to add non-sketch to sketchbook")
        return
    end

    ---@type JOP.Sketchbook.sketch
    local newSketch = {
        itemId = painting.item.id,
        data = painting.dataHolder.data.joyOfPainting,
        addedAt = os.time(),
    }

    --add to sketch list
    self.currentSketchIndex = self.currentSketchIndex + 1
    if self.data.sketches == nil then
        logger:debug("Creating sketches array")
        self.data.sketches = {}
     end
    logger:debug("Sketches: %s", self.data.sketches)
    table.insert(self.data.sketches, self.currentSketchIndex, newSketch)

    --remove from inventory
    CraftingFramework.CarryableContainer.removeItem{
        item = e.item,
        itemData = itemData,
        reference = tes3.player,
        playSound = false
    }
    HighResCache.markSketchbookAddition(newSketch.data.paintingTexture, newSketch.data.artStyle, newSketch.addedAt)
    tes3.messageBox('"%s" added to sketchbook.', newSketch.data.paintingName)

    if e.showMenu then
        self:createSketchMenu()
    end
    tes3.playSound{
        sound = "scroll",
        reference = tes3.player
    }
end

---Add sketch to the end of the list
---@param e { item: tes3item|tes3misc, itemData: tes3itemData, showMenu: boolean? }
function Sketchbook:appendSketch(e)
    self.currentSketchIndex = #self.data.sketches
    self:addSketch(e)
end

---@return JOP.Sketchbook.sketch
function Sketchbook:getCurrentSketch()
    return self.data.sketches[self.currentSketchIndex]
end

function Sketchbook:getSketchObject(sketch)
    if not sketch then sketch = self:getCurrentSketch() end
    if not sketch then
        logger:error("getSketchObject: Tried to get non-existent sketch")
        return nil
    end
    return tes3.getObject(sketch.itemId) --[[@as JOP.tes3itemChildren]]
end

function Sketchbook:removeSketch()
    --if no sketches, do nothing
    if #self.data.sketches == 0 then
        return
    end
    --check sketch exists at index
    if not self:getCurrentSketch() then
        logger:error("Tried to remove non-existent sketch")
    end
    local currentSketchObject = self:getSketchObject()
    if not currentSketchObject then
        logger:error("Tried to remove non-existent sketch")
        return
    end

    --remove current sketch
    ---@type JOP.Sketchbook.sketch
    local currentSketch = table.remove(self.data.sketches, self.currentSketchIndex)
    if self.currentSketchIndex > #self.data.sketches then
        self.currentSketchIndex = self.currentSketchIndex - 1
    end

    logger:debug("removing sketch %s", currentSketch.itemId)
    tes3.addItem{
        item = currentSketchObject,
        reference = tes3.player,
        playSound = false,
    }
    local itemData = tes3.addItemData{
        to = tes3.player,
        item = currentSketch.itemId,
    }
    itemData.data.joyOfPainting = currentSketch.data
    tes3.messageBox('"%s" removed from sketchbook.', currentSketch.data.paintingName)
    self:createSketchMenu()
    tes3.playSound{
        sound = "scroll",
        reference = tes3.player
    }
end

function Sketchbook:selectSketch()
    --selectInventoryMenu filtering on artwork that doesn't require an easel
    CraftingFramework.InventorySelectMenu.open{
        title = "Select a sketch to add to your sketchbook.",
        noResultsText = "No sketches found.",
        filter = function(e)
            local painting = Painting:new{
                item = e.item,
                itemData = e.itemData,
            }
            return painting:isSketch()
        end,
        callback = function(e)
            if e.item then
                self:addSketch(e)
            end
        end
    }
end

function Sketchbook:createBaseMenu()
    local menu = tes3ui.findMenu("JOP_SketchbookMenu")
    if menu then
        menu:destroy()
    end
    menu = tes3ui.createMenu{
        id = "JOP_SketchbookMenu",
        fixedFrame = true,
    }
    local content = menu:getContentElement()
    content.flowDirection = "top_to_bottom"
    content.childAlignX = 0.5
    return menu
end

function Sketchbook:createTitle(parent)
    local titleText = self.item.name
    if self.data.sketchbookName then
        titleText = string.format("%s: %s", titleText, self.data.sketchbookName)
    end

    local title = parent:createLabel{
        id = "JOP_SketchbookTitle",
        text = titleText,
    }
    title.absolutePosAlignX = 0.5
    title.color = tes3ui.getPalette("header_color")
    return title
end

function Sketchbook:createSubtitle(parent)
    --Show sketch index out of tota
    local subtitle = parent:createLabel{text ="(Empty)"}
    subtitle.absolutePosAlignX = 0.5

    ---@type JOP.Sketchbook.sketch
    local currentSketch = self:getCurrentSketch()
    if currentSketch then
        --Add sketch name
        subtitle.text = string.format( '"%s"', currentSketch.data.paintingName)
   end
end

---@param parent tes3uiElement
function Sketchbook:createSketchBlock(parent)

    local block = parent:createBlock{
        id = "JOP_Sketchbook_SketchBlock",
    }
    block.width = 640
    block.height = 512
    block.flowDirection = "top_to_bottom"
    block.childAlignX = 0.5

    ---@type JOP.Sketchbook.sketch
    local currentSketch = self:getCurrentSketch()
    if currentSketch then
        UIHelper.createPaintingImage(block,{
            paintingName = currentSketch.data.paintingName,
            paintingTexture = currentSketch.data.paintingTexture,
            canvasId = currentSketch.data.canvasId,
        })
    else
        --create a big rect instead
        local rect = block:createRect{
            id = "JOP_Sketchbook_EmptyRect",
            color = {0,0,0},
        }
        rect.width = 640
        rect.height = 512
    end
end

function Sketchbook:createNameField(parent)
    ---@type JOP.Sketchbook.sketch
    local currentSketch = self:getCurrentSketch()
    if currentSketch then
        local nameField = UIHelper.createNamePaintingField(parent,{
            dataHolder = currentSketch.data,
            callback = function()
                tes3.messageBox("Renamed to '%s'", currentSketch.data.paintingName)
                self:createSketchMenu()
            end
        })
        -- MCM supplies extra indentation and input margins; this menu owns
        -- the spacing so the Rename row aligns with the other controls.
        for _, element in ipairs({
            nameField.elements.outerContainer,
            nameField.elements.innerContainer,
            nameField.elements.border,
            nameField.elements.inputField,
        }) do
            element.borderAllSides = 0
            element.borderLeft = 0
            element.borderRight = 0
            element.borderTop = 0
            element.borderBottom = 0
            element.paddingAllSides = 0
            element.paddingLeft = 0
            element.paddingRight = 0
            element.paddingTop = 0
            element.paddingBottom = 0
        end
        nameField.elements.outerContainer.borderBottom = CONTROL_GAP
        nameField.elements.innerContainer.childAlignY = 0.5
        nameField.elements.border.paddingLeft = 4
        nameField.elements.border.paddingRight = 4
        nameField.elements.border.paddingTop = 2
        nameField.elements.border.paddingBottom = 2
        setControlButtonSpacing(nameField.elements.submitButton, CONTROL_GAP)
    end
end

function Sketchbook:setButtonState(button, enabled)
    button.disabled = not enabled
    if enabled then
        button.widget.state = 1
    else
        button.widget.state = 2
    end
end


function Sketchbook:createSketchButton(e)
    local parent = e.parent
    local text = e.text
    local callback = e.callback
    local id = e.id or string.format("JOP_SketchbookButton_%s", string.gsub(text, " ", "_"))
    local button = parent:createButton{
        id = id,
        text = text
    }
    setControlButtonSpacing(button, #parent.children > 1 and CONTROL_GAP or 0)
    if e.enabled == nil then e.enabled = true end
    button:register("mouseClick", callback)
    self:setButtonState(button, e.enabled)
    button.widthProportional = 1.0
    return button
end

function Sketchbook:createNavbar(parent)
    --Previous and Next buttons
    local topRow = createControlRow(parent, "JOP_SketchbookNav")

    --First
    self:createSketchButton{
        parent = topRow,
        text = "|<",
        enabled = self.currentSketchIndex > 1,
        callback = function()
            self.currentSketchIndex = 1
            self:createSketchMenu()
            tes3.playSound{
                sound = "scroll",
                reference = tes3.player
            }
        end
    }
    --Previous
    self:createSketchButton{
        parent = topRow,
        text = "<<",
        enabled = self.currentSketchIndex > 1,
        callback = function()
            self.currentSketchIndex = self.currentSketchIndex - 1
            self:createSketchMenu()
            tes3.playSound{
                sound = "scroll",
                reference = tes3.player
            }
        end
    }

    --Display current out of total
    local thinBorder = topRow:createThinBorder()
    thinBorder.autoHeight = true
    thinBorder.autoWidth = true
    thinBorder.borderAllSides = 0
    thinBorder.borderLeft = CONTROL_GAP
    thinBorder.borderRight = 0
    thinBorder.borderTop = 0
    thinBorder.borderBottom = 0
    thinBorder.paddingLeft = 4
    thinBorder.paddingRight = 4
    thinBorder.paddingTop = 2
    thinBorder.paddingBottom = 2
    thinBorder:createLabel{
        text = string.format("(%d/%d)", self.currentSketchIndex, #self.data.sketches),
    }

    --Next
    self:createSketchButton{
        parent = topRow,
        text = ">>",
        enabled = self.currentSketchIndex < #self.data.sketches,
        callback = function()
            self.currentSketchIndex = self.currentSketchIndex + 1
            self:createSketchMenu()
            tes3.playSound{
                sound = "scroll",
                reference = tes3.player
            }
        end
    }
    --Last
    self:createSketchButton{
        parent = topRow,
        text = ">|",
        enabled = self.currentSketchIndex < #self.data.sketches,
        callback = function()
            self.currentSketchIndex = #self.data.sketches
            self:createSketchMenu()
            tes3.playSound{
                sound = "scroll",
                reference = tes3.player
            }
        end
    }

end

function Sketchbook:playerHasSketches()
    --check player inventory for sketches
    for _, result in pairs(CraftingFramework.CarryableContainer.getInventory()) do
        local stack = result.stack
        --iterate variables
        if stack.variables then
            for _, itemData in pairs(stack.variables) do
                local painting = Painting:new{
                    item = stack.object,
                    itemData = itemData,
                }
                if painting:isSketch() then
                    return true
                end
            end
        end
    end
    return false
end

-- Resolve the proportions used by the in-game painting viewer. Book exports
-- snapshot this value so later changes to a sketch cannot change its output.
local function exportCanvasRatio(canvasId)
    local canvas = canvasId and config.canvases[canvasId]
    local frame = canvas and config.frameSizes[canvas.frameSize]
    local ratio = frame and frame.aspectRatio
    if type(ratio) == "number" and ratio > 0 and ratio < math.huge then
        return ratio
    end
    logger:warn("Export: unknown canvas %s; preserving texture proportions", tostring(canvasId))
end

local function readExportFile(path, count)
    local file = assert(io.open(path, "rb"))
    local data, readError = file:read(count or "*a")
    local closed, closeError = file:close()
    assert(data and closed, readError or closeError or "Could not read image")
    return data
end

local function removeExportFile(path)
    local removed, err, code = os.remove(path)
    if not removed and code ~= 2 then
        logger:warn("Export: cannot remove temporary file %s: %s", path, tostring(err))
    end
end

-- imagelib's DDS decoder accepts DXT textures but not legacy uncompressed RGB.
-- Bridge those pixels to a top-down BGRA TGA, which its normal loader supports.
local function rgbDDSToTGA(data, width, height, uint32)
    local bit = require("bit")
    local bits = uint32(89, true)
    assert(bits == 24 or bits == 32, "Unsupported DDS RGB bit depth")
    local pixelSize = bits / 8
    local pitch = width * pixelSize
    if bit.band(uint32(9, true), 8) ~= 0 then
        pitch = uint32(21, true)
        assert(pitch >= width * pixelSize, "Invalid DDS row pitch")
    end
    assert(#data >= 128 + pitch * height, "Truncated DDS RGB data")
    local channels, usedMask = {}, 0
    for i, offset in ipairs({93, 97, 101, 105}) do
        local mask = uint32(offset, true)
        assert(mask < 2 ^ bits and bit.band(mask, usedMask) == 0, "Invalid DDS channel masks")
        usedMask = bit.bor(usedMask, mask)
        if mask ~= 0 then
            local shift, max = 0, mask
            while max % 2 == 0 do max = max / 2; shift = shift + 1 end
            assert(bit.band(max, max + 1) == 0, "Noncontiguous DDS channel mask")
            channels[i] = { divisor = 2 ^ shift, max = max }
        end
    end
    local function channel(value, index, fallback)
        local c = channels[index]
        if not c then return fallback end
        return math.floor((math.floor(value / c.divisor) % (c.max + 1)) * 255 / c.max + 0.5)
    end
    local rows = {
        string.char(0, 0, 2) .. string.rep("\0", 9)
            .. string.char(width % 256, math.floor(width / 256), height % 256, math.floor(height / 256), 32, 0x28)
    }
    for y = 0, height - 1 do
        local row = {}
        for x = 0, width - 1 do
            local offset = 129 + y * pitch + x * pixelSize
            local b, g, r, a = data:byte(offset, offset + pixelSize - 1)
            local value = b + g * 256 + r * 65536 + (a or 0) * 16777216
            row[#row + 1] = string.char(channel(value, 3, b), channel(value, 2, g),
                channel(value, 1, r), channel(value, 4, 255))
        end
        rows[#rows + 1] = table.concat(row)
    end
    return table.concat(rows)
end

-- Both exports use the existing image library to validate, resample and encode.
-- Keep the source height and change width to match the canvas, independent of
-- the player's viewport. Only new export files are ever written.
local function writeTexturePNG(source, ratio, outputPath, canvasId)
    local header = readExportFile(source, 128)
    local function uint32(offset, littleEndian)
        local a, b, c, d = header:byte(offset, offset + 3)
        assert(d, "Truncated image header")
        if littleEndian then return a + b * 256 + c * 65536 + d * 16777216 end
        return a * 16777216 + b * 65536 + c * 256 + d
    end
    local width, height, format
    if header:sub(1, 8) == string.char(137, 80, 78, 71, 13, 10, 26, 10) then
        assert(header:sub(13, 16) == "IHDR", "Invalid PNG header")
        width, height, format = uint32(17), uint32(21), "png"
    else
        assert(header:sub(1, 4) == "DDS " and #header == 128
            and uint32(5, true) == 124 and uint32(77, true) == 32, "Invalid DDS header")
        width, height, format = uint32(17, true), uint32(13, true), "dds"
    end
    local function validDimensions(w, h)
        return w > 0 and h > 0 and w <= 8192 and h <= 8192 and w * h <= 16777216
    end
    assert(validDimensions(width, height), "Unsupported source image dimensions")
    local outputWidth = ratio and math.max(1, math.floor(height * ratio + 0.5)) or width
    assert(validDimensions(outputWidth, height), "Unsupported export image dimensions")
    local stagedSource, stagedMask
    local ok, err = pcall(function()
        local stagedData
        if format == "dds" and require("bit").band(uint32(81, true), 4) == 0 then
            assert(require("bit").band(uint32(81, true), 0x40) ~= 0, "Unsupported DDS pixel format")
            stagedData = rgbDDSToTGA(readExportFile(source), width, height, uint32)
            format = "tga"
        end
        -- imagelib selects its decoder by extension. Stage mismatched files
        -- under their detected format without changing the original texture.
        if stagedData or source:lower():sub(-4) ~= "." .. format then
            stagedSource = outputPath .. ".source." .. format
            local data = stagedData or readExportFile(source)
            local file = assert(io.open(stagedSource, "wb"))
            local wrote, writeError = file:write(data)
            local closed, closeError = file:close()
            assert(wrote and closed, writeError or closeError or "Could not stage image")
            source = stagedSource
        end
        local imageLib = assert(include("imagelib"), "Image library unavailable")
        local image = assert(imageLib.Image.fromPath(source), "Could not decode image")
        if outputWidth ~= width then image:resizeHard(outputWidth, height) end
        if canvasId then
            local canvas = assert(config.canvases[canvasId], "Unknown high-resolution canvas")
            local maskPath = tes3.installDirectory .. "\\" .. common.getCanvasTexture(canvas.canvasTexture)
            local maskOK, mask = pcall(imageLib.Image.fromPath, maskPath)
            if not maskOK then
                -- Legacy RGB DDS masks need the same decoder bridge as artwork.
                stagedMask = outputPath .. ".mask.png"
                writeTexturePNG(maskPath, nil, stagedMask)
                mask = imageLib.Image.fromPath(stagedMask)
            end
            for _ = 1, math.floor((canvas.baseRotation or 0) / 90) do mask:rotate90() end
            -- applyAlphaMask adopts the mask dimensions. Resize the mask to
            -- the original, never the original to the in-game texture size.
            mask:resizeHard(outputWidth, height)
            image:applyAlphaMask(mask)
        end
        image:save(outputPath)
    end)
    if stagedSource then removeExportFile(stagedSource) end
    if stagedMask then removeExportFile(stagedMask) end
    if not ok then
        removeExportFile(outputPath)
        error(err)
    end
end

local function writePaintingPNG(texture, ratio, outputPath, canvasId, artStyle)
    assert(type(texture) == "string" and texture ~= "" and not texture:find('[\\/:*?"<>|%c]')
        and not texture:find("..", 1, true), "Invalid texture filename")
    local original = HighResCache.find(texture, artStyle)
    if original and canvasId then
        local ok, err = pcall(writeTexturePNG, original, nil, outputPath, canvasId)
        if ok then return true end
        logger:warn("High-resolution export unavailable for %s; using game texture: %s", texture, tostring(err))
    end
    writeTexturePNG(tes3.installDirectory .. "\\Data Files\\Textures\\jop\\p\\" .. texture, ratio, outputPath)
    return false
end

-- Personal, read-only PNG export for the currently displayed sketch.
-- The sketchbook uses the same paintingTexture file that it draws in the UI.
-- Do not trust a .png extension alone: a DDS renamed as PNG would be corrupt.
local function exportSketchPNG(sketch, sketchIndex)
    if not sketch or not sketch.data or type(sketch.data.paintingTexture) ~= "string" then
        tes3.messageBox("No sketch image is available to export.")
        return
    end

    local texture = sketch.data.paintingTexture
    local lfs = require("lfs")
    local folder = tes3.installDirectory .. "\\Data Files\\MWSE\\exports\\Joy_of_Painting"
    local parent = tes3.installDirectory
    for _, part in ipairs({ "Data Files", "MWSE", "exports", "Joy_of_Painting" }) do
        parent = parent .. "\\" .. part
        if not lfs.attributes(parent, "mode") then
            local ok, err = lfs.mkdir(parent)
            if not ok then
                logger:error("PNG export: cannot create %s: %s", parent, tostring(err))
                tes3.messageBox("Could not create the PNG export directory. See MWSE.log.")
                return
            end
        end
        if lfs.attributes(parent, "mode") ~= "directory" then
            tes3.messageBox("PNG export path is not a directory.")
            return
        end
    end

    local name = tostring(sketch.data.paintingName or "Untitled")
    name = name:gsub("[^%w%-_ ]", ""):gsub("%s+", "_"):sub(1, 70)
    if name == "" then name = "Untitled" end
    local path
    for n = 1, 99999 do
        local candidate = string.format("%s\\Sketch_%03d_%s_%05d.png", folder, sketchIndex, name, n)
        if not lfs.attributes(candidate, "mode") and not lfs.attributes(candidate .. ".tmp.png", "mode") then
            path = candidate
            break
        end
    end
    if not path then
        tes3.messageBox("PNG export folder is full.")
        return
    end

    local tempPath = path .. ".tmp.png"
    local highResolution
    local ok, err = pcall(function()
        highResolution = writePaintingPNG(texture, exportCanvasRatio(sketch.data.canvasId), tempPath,
            sketch.data.canvasId, sketch.data.artStyle)
        assert(os.rename(tempPath, path))
    end)
    if not ok then
        removeExportFile(tempPath)
        logger:error("PNG export failed for %s: %s", texture, tostring(err))
        tes3.messageBox("PNG export failed. See MWSE.log for details.")
        return
    end
    logger:info("Exported sketch PNG: %s", path)
    tes3.messageBox("Exported %s (%s) to Data Files\\MWSE\\exports\\Joy_of_Painting\\", name,
        highResolution and "high resolution" or "standard resolution")
end

-- Private whole-book export. Read-only with respect to game and painting data.
local bookExportBusy = false
local cancelBookExport
-- MWSE cancels frame timers on load; release the file and busy state as well.
event.register("loaded", function()
    if cancelBookExport then cancelBookExport() end
end)
local function escapeHTML(value)
    return (tostring(value or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&#39;"))
end

local function base64(data)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local out, block = {}, {}
    local function char(n) return alphabet:sub(n + 1, n + 1) end
    for i = 1, #data, 3 do
        local a, b, c = data:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        block[#block + 1] = char(math.floor(n / 262144)) .. char(math.floor(n / 4096) % 64)
            .. (b and char(math.floor(n / 64) % 64) or "=") .. (c and char(n % 64) or "=")
        if #block >= 4096 then out[#out + 1] = table.concat(block); block = {} end
    end
    out[#out + 1] = table.concat(block)
    return table.concat(out)
end

-- Embed decorations once per document. Missing optional assets retain CSS
-- fallbacks and must not prevent a player's artwork from being exported.
local function exportPresentation(imagePath)
    local style = { require("mer.joyOfPainting.services.SketchbookExportStyle") }
    local root = tes3.installDirectory .. "\\Data Files\\"
    for _, asset in ipairs({
        { property = "--leather-texture", filename = "stitchedleather.dds" },
    }) do
        local ok, data = pcall(function()
            writeTexturePNG(root .. "Textures\\jop\\" .. asset.filename, nil, imagePath)
            return base64(readExportFile(imagePath))
        end)
        removeExportFile(imagePath)
        if ok then
            style[#style + 1] = ':root{' .. asset.property .. ':url("data:image/png;base64,' .. data .. '")}'
        else
            logger:warn("Export background %s unavailable: %s", asset.filename, tostring(data))
        end
    end
    local ok, font, license = pcall(function()
        local folder = root .. "MWSE\\mods\\mer\\joyOfPainting\\assets\\fonts\\"
        -- Require the licence as well as the font so every embedded copy carries it.
        local licenseText = readExportFile(folder .. "Pelagiad-LICENSE.txt")
        return base64(readExportFile(folder .. "Pelagiad.ttf")), licenseText
    end)
    if ok then
        style[#style + 1] = '@font-face{font-family:"Pelagiad";src:url("data:font/ttf;base64,'
            .. font .. '") format("truetype");font-weight:400;font-style:normal;font-display:swap}'
    else
        logger:warn("Export font unavailable: %s", tostring(font))
    end
    return table.concat(style, "\n"), ok and '<template id="pelagiad-license"><pre>'
        .. escapeHTML(license) .. '</pre></template>' or ""
end

-- outputRoot is optional for local previews; in-game exports use the normal folder.
function Sketchbook:exportHTML(outputRoot)
    local book = self
    if bookExportBusy then tes3.messageBox("A sketchbook export is already running."); return end
    local sketches = {}
    for i, sketch in ipairs(book.data.sketches or {}) do
        local d = sketch.data or {}
        local location = d.location
        if type(location) == "table" then location = location.cellName end
        sketches[i] = { name = d.paintingName or "Untitled", texture = d.paintingTexture,
            ratio = exportCanvasRatio(d.canvasId),
            canvasId = d.canvasId, artStyle = d.artStyle,
            location = type(location) == "string" and location or nil }
    end
    if #sketches == 0 then tes3.messageBox("This sketchbook is empty."); return end
    local title = tostring(book.data.sketchbookName or book.item.name or "Sketchbook")
    local author = tostring(tes3.player.object.name or "Unknown artist")
    local function safeName(name)
        name = name:gsub("[^%w%-_ ]", ""):gsub("%s+", "_"):sub(1, 60)
        return name ~= "" and name or "Sketchbook"
    end
    local file, tempPath, finalPath, folder, imagePath
    local function cleanup()
        if file then pcall(function() file:close() end); file = nil end
        if tempPath then removeExportFile(tempPath) end
        if imagePath then removeExportFile(imagePath) end
        bookExportBusy = false
        cancelBookExport = nil
    end
    local function fail(err)
        cleanup()
        logger:error("Sketchbook export failed: %s", tostring(err))
        tes3.messageBox("Sketchbook export failed. See MWSE.log.")
    end
    local function write(s) assert(file:write(s)) end
    bookExportBusy = true
    cancelBookExport = function()
        cleanup()
        logger:info("Sketchbook export cancelled by loading a save")
    end
    local ok, err = pcall(function()
        local lfs = require("lfs")
        local parent = outputRoot or tes3.installDirectory
        local parts = outputRoot and {} or {"Data Files", "MWSE", "exports", "Joy_of_Painting"}
        parts[#parts + 1] = "Character_" .. safeName(author)
        for _, part in ipairs(parts) do
            parent = parent .. "\\" .. part
            if not lfs.attributes(parent, "mode") then assert(lfs.mkdir(parent)) end
            assert(lfs.attributes(parent, "mode") == "directory", "Export path is not a directory")
        end
        for n = 1, 99999 do
            local candidate = string.format("%s\\%s_%03d", parent, safeName(title), n)
            if not lfs.attributes(candidate, "mode") then
                assert(lfs.mkdir(candidate)); folder = candidate; break
            end
        end
        assert(folder, "No free export folder")
        imagePath = folder .. "\\Artwork.tmp.png"
        finalPath = folder .. "\\Sketchbook.html"
        tempPath = finalPath .. ".tmp"
        file = assert(io.open(tempPath, "wb"))
        local style, license = exportPresentation(imagePath)
        write('<!doctype html><html lang="en"><head><meta charset="windows-1252"><meta name="viewport" content="width=device-width, initial-scale=1"><title>'
            .. escapeHTML(title) .. '</title><style>' .. style .. '</style></head><body>'
            .. license .. '<section class="page cover"><div class="cover-title"><h1>'
            .. escapeHTML(title) .. '</h1><span class="cover-rule" aria-hidden="true"></span><p class="cover-byline">by</p><p class="author">'
            .. escapeHTML(author) .. '</p></div><p class="cover-count">' .. #sketches .. ' sketches</p></section>')
    end)
    if not ok then fail(err); return end
    local index, failures, highResolutionCount = 1, 0, 0
    local function step()
        local success, problem = pcall(function()
            local sketch = sketches[index]
            if not sketch then
                write('</body></html>')
                local closed, closeError = file:close(); file = nil; assert(closed, closeError)
                assert(os.rename(tempPath, finalPath)); tempPath = nil
                bookExportBusy = false
                cancelBookExport = nil
                logger:info("Exported sketchbook: %s (%d missing)", finalPath, failures)
                tes3.messageBox("Sketchbook exported: %d/%d images (%d high-res, %d standard). See MWSE/exports/Joy_of_Painting.",
                    #sketches - failures, #sketches, highResolutionCount, #sketches - failures - highResolutionCount)
                return
            end
            write('<section class="page"><figure><div class="artwork">')
            local imageOK, encoded, highResolution = pcall(function()
                local usedOriginal = writePaintingPNG(sketch.texture, sketch.ratio, imagePath, sketch.canvasId, sketch.artStyle)
                return base64(readExportFile(imagePath)), usedOriginal
            end)
            removeExportFile(imagePath)
            if imageOK then
                if highResolution then highResolutionCount = highResolutionCount + 1 end
                write('<img alt="' .. escapeHTML(sketch.name) .. '" src="data:image/png;base64,' .. encoded .. '">')
            else
                failures = failures + 1
                logger:error("Sketchbook image %d failed: %s", index, tostring(encoded))
                write('<p class="missing">Artwork unavailable</p>')
            end
            write('</div><figcaption><h2>' .. escapeHTML(sketch.name) .. '</h2>')
            if sketch.location and sketch.location ~= "" then write('<p class="location">' .. escapeHTML(sketch.location) .. '</p>') end
            write('</figcaption></figure>')
            write('<p class="number">' .. index .. ' / ' .. #sketches .. '</p></section>')
            index = index + 1
            timer.frame.delayOneFrame(step)
        end)
        if not success then fail(problem) end
    end
    local scheduled, scheduleError = pcall(function() timer.frame.delayOneFrame(step) end)
    if not scheduled then fail(scheduleError) end
end

function Sketchbook:createActionButtons(parent)
    --Add, remove and close buttons

    ---@type tes3uiElement
    local bottomRow = createControlRow(parent, "JOP_SketchbookActions", true)

    self:createSketchButton{
        parent = bottomRow,
        text = "Add Sketch",
        enabled = self:playerHasSketches(),
        callback = function()
            self:selectSketch()
        end
    }
    --remove
    self:createSketchButton{
        parent = bottomRow,
        text = "Remove Sketch",
        enabled = self:getCurrentSketch() ~= nil,
        callback = function()
            self:removeSketch()
        end
    }

    if self.reference then
        --take sketchbook
        self:createSketchButton{
            parent = bottomRow,
            text = "Pick Up",
            callback = function()
                self:close()
                common.pickUp(self.reference)
            end,
        }
    end

    --close
    self:createSketchButton{
        id = "JOP_SketchbookMenu_ExitButton",
        parent = bottomRow,
        text = "Close",
        callback = function()
            self:close()
        end
    }
end


function Sketchbook:createSketchMenu()
    self.data.sketches = self.data.sketches or {}
    self.menu = self:createBaseMenu()
    self:createTitle(self.menu)
    self:createSubtitle(self.menu)
    self:createSketchBlock(self.menu)
    local block = self.menu:createBlock()
    block.flowDirection = "top_to_bottom"
    block.width = 600
    block.autoHeight = true
    block.paddingAllSides = 0
    block.borderAllSides = 0
    self:createNavbar(block)
    self:createNameField(block)
    -- Separate row prevents the extra export control from obscuring Close.
    local exportRow = createControlRow(block, "JOP_SketchbookExports")
    self:createSketchButton{
        parent = exportRow,
        text = "Export PNG",
        enabled = self:getCurrentSketch() ~= nil,
        callback = function()
            exportSketchPNG(self:getCurrentSketch(), self.currentSketchIndex)
        end
    }
    self:createSketchButton{
        parent = exportRow,
        text = "Export Sketchbook",
        enabled = self:getCurrentSketch() ~= nil,
        callback = function()
            self:exportHTML()
        end
    }
    self:createActionButtons(block)
    tes3ui.enterMenuMode(self.menu.id)
    self.menu:updateLayout()
    self.menu:updateLayout()
    self.menu:updateLayout()
end

function Sketchbook:open()
    timer.frame.delayOneFrame(function()
        self:createSketchMenu()
        tes3.playSound{
            sound = "scroll",
            reference = tes3.player
        }
    end)
end

function Sketchbook:rename()
    local menu = UIHelper.createBaseMenu("JOP.NamePaintingMenu")
    menu:createLabel{
        text = "Enter a new name for your sketchbook:",
    }
    local textField = mwse.mcm.createTextField(menu, {
        buttonText = "Submit",
        variable = mwse.mcm.createTableVariable{
            id = "sketchbookName",
            table = self.data,
        },
        callback = function()
            if self.data.sketchbookName == "" then
                self.data.sketchbookName = nil
            end
            if self.data.sketchbookName then
                tes3.messageBox("Sketchbook renamed to: %s", self.data.sketchbookName)
            end
            menu:destroy()
            tes3ui.leaveMenuMode()
        end,
    })
    tes3ui.acquireTextInput(textField.elements.inputField)
    tes3ui.enterMenuMode("JOP.NamePaintingMenu")
end

function Sketchbook:activate()
    local buttons = {
        {
            text = "Open",
            callback = function()
                timer.frame.delayOneFrame(function()
                    self:open()
                end)
            end,
        },
        {
            text = "Rename",
            callback = function()
                timer.frame.delayOneFrame(function()
                    self:rename()
                end)
            end,
        },
    }
    if self.reference then
        buttons[#buttons + 1] = {
            text = "Pick Up",
            callback = function()
                common.pickUp(self.reference)
            end,
        }
    end
    tes3ui.showMessageMenu{
        message = self.item.name,
        buttons = buttons,
        cancels = true,
    }
end

function Sketchbook:doTooltip(parent)
    local numSketches = self.data.sketches and #self.data.sketches or 0
    local labelText = string.format("Sketches: %d", numSketches)
    parent:createLabel{ text = labelText }
    if self.data.sketchbookName then
        labelText = string.format('"%s"', self.data.sketchbookName)
        parent:createLabel{ text = labelText }
    end
end

function Sketchbook:close()
    tes3ui.leaveMenuMode()
    self.menu:destroy()
end



return Sketchbook
