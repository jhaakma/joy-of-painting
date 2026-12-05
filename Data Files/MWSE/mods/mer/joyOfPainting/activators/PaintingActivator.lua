local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("PaintingActivator")
local Painting = require("mer.joyOfPainting.items.Painting")
local Activator = require("mer.joyOfPainting.services.AnimatedActivator")
local ArtStyle = require("mer.joyOfPainting.items.ArtStyle")
local PhotoMenu = require("mer.joyOfPainting.services.PhotoMenu")

---Paint over an existing painting
---@param painting JOP.Painting
---@param artStyle JOP.ArtStyle
local function paintOver(painting, artStyle)
    if not painting:getCanvasConfig() then
        logger:error("No canvas data found for %s", painting.data.canvasId)
        return
    end

    local existingTexture = painting.data.paintingTexture
    if not existingTexture then
        logger:error("No existing painting texture found")
        return
    end

    -- For world references (paper paintings)
    if painting.reference then
        timer.delayOneFrame(function()
            PhotoMenu:new{
                getCanvasConfig = function()
                    return painting:getCanvasConfig()
                end,
                existingPaintingTexture = existingTexture,
                artStyle = config.artStyles[artStyle.id],
                doRotate = function(photoMenu)
                    local newRef = painting:rotate("scroll")
                    painting = Painting:new{
                        reference = newRef
                    }
                    photoMenu.painting = painting
                end,
                captureCallback = function(e)
                    painting.data.paintingTexture = e.paintingTexture
                    painting.data.location = e.location
                    painting.data.subjects = e.subjects
                    painting:doPaintAnim()
                end,
                cancelCallback = function()
                    logger:debug("Cancelling paint over")
                    tes3.messageBox("You abandon painting over the canvas.")
                end,
                closeCallback = function()
                    -- Only clear temporary data if capture was started but not finished
                    if painting.data.paintingTexture and not painting.data.paintingId then
                        logger:debug("Clearing incomplete paint over data")
                        painting:clearData()
                    end
                end,
                finalCallback = function(e)
                    logger:debug("Painting over with new name: %s", e.paintingName)
                    painting.data.artStyle = artStyle.id
                    local newPaintingObject = painting:createPaintingObject()
                    local newPaper = tes3.createReference{
                        object = newPaintingObject,
                        position = painting.reference.position,
                        orientation = painting.reference.orientation,
                        cell = painting.reference.cell,
                        scale = painting.reference.scale,
                    }
                    newPaper.data.joyOfPainting = {}
                    local paperPainting = Painting:new{
                        reference = newPaper
                    }
                    for _, field in ipairs(Painting.canvasFields) do
                        paperPainting.data[field] = painting.data[field]
                    end
                    paperPainting.data.paintingId = newPaintingObject.id
                    paperPainting.data.canvasId = painting.data.canvasId
                    paperPainting.data.paintingName = e.paintingName
                    paperPainting:doVisuals()

                    tes3.messageBox("Successfully painted over %s", newPaintingObject.name)
                    for _, field in ipairs(Painting.canvasFields) do
                        assert(paperPainting.data[field] ~= nil, string.format("Missing field %s", field))
                    end
                    painting.reference:delete()
                end
            }:open()
        end)
    -- For inventory items (equipped paintings)
    elseif painting.item and painting.dataHolder then
        logger:debug("Paint over from inventory for item: %s", painting.item.id)
        timer.delayOneFrame(function()
            PhotoMenu:new{
                getCanvasConfig = function()
                    return painting:getCanvasConfig()
                end,
                existingPaintingTexture = existingTexture,
                artStyle = config.artStyles[artStyle.id],
                captureCallback = function(e)
                    painting.data.paintingTexture = e.paintingTexture
                    painting.data.location = e.location
                    painting.data.subjects = e.subjects
                end,
                doRotate = function(photoMenu)
                    painting:rotate("scroll")
                    painting = Painting:new{
                        item = painting.item,
                        itemData = painting.dataHolder,
                    }
                    photoMenu.painting = painting
                end,
                closeCallback = function()
                    -- Only clear temporary data if capture was started but not finished
                    if painting.data.paintingTexture and not painting.data.paintingId then
                        logger:debug("Clearing incomplete paint over data from inventory")
                        painting:clearData()
                    end
                end,
                finalCallback = function(e)
                    logger:debug("Painting over inventory item with new name: %s", e.paintingName)
                    painting.data.artStyle = artStyle.id
                    local newPaintingObject = painting:createPaintingObject()
                    tes3.removeItem{
                        reference = tes3.player,
                        item = painting.item,
                        itemData = painting.dataHolder,
                        playSound = false,
                    }
                    tes3.addItem{
                        reference = tes3.player,
                        item = newPaintingObject,
                        updateGUI = true,
                    }
                    local itemData = tes3.addItemData{
                        to = tes3.player,
                        item = newPaintingObject,
                    }

                    itemData.data.joyOfPainting = {}
                    local paperPainting = Painting:new{
                        item = painting.item,
                        itemData = itemData,
                    }
                    for _, field in ipairs(Painting.canvasFields) do
                        paperPainting.data[field] = painting.data[field]
                    end

                    paperPainting.data.paintingId = newPaintingObject.id
                    paperPainting.data.canvasId = painting.data.canvasId
                    paperPainting.data.paintingName = e.paintingName

                    tes3.messageBox("Successfully painted over %s", newPaintingObject.name)
                    for _, field in ipairs(Painting.canvasFields) do
                        assert(paperPainting.data[field] ~= nil, string.format("Missing field %s", field))
                    end
                end
            }:open()
        end)
    end
end

---@param e equipEventData|activateEventData
local function activate(e)
    local painting = Painting:new{
        reference = e.target,
        item = e.item,
        itemData = e.itemData,
    }
    local header
    local message = painting.item.name
    if painting:hasPaintingData() then
        header = painting.item.name
        message = string.format('"%s"', painting.data.paintingName)
    end

    tes3ui.showMessageMenu{
        header = header,
        message = message,
        buttons = {
            {
                text = "View",
                callback = function()
                    painting:paintingMenu()
                end,
                showRequirements = function()
                    return painting:hasPaintingData()
                end
            },
            {
                text = "Paint Over",
                callback = function()
                    logger:debug("Selected paint over for %s", painting.item.id)
                    local canvasConfig = painting:getCanvasConfig()
                    if canvasConfig and not canvasConfig.requiresEasel then
                        local buttons = {}
                        for _, artStyleData in pairs(config.artStyles) do
                            local artStyle = ArtStyle:new(artStyleData)
                            if not artStyle.requiresEasel then
                                table.insert(buttons, artStyle:getButton(function()
                                    paintOver(painting, artStyle)
                                end))
                            end
                        end
                        tes3ui.showMessageMenu{
                            text = "Select Art Style",
                            buttons = buttons,
                            cancels = true
                        }
                    else
                        tes3.messageBox("This painting requires an easel to paint over.")
                    end
                end,
                showRequirements = function()
                    local canvasConfig = painting:getCanvasConfig()
                    -- Only show for paper-based paintings (not easel paintings)
                    return painting:hasPaintingData() and canvasConfig and not canvasConfig.requiresEasel
                end
            },
            {
                text = "Rotate",
                callback = function()
                    painting:rotate()
                end,
                showRequirements = function()
                    return painting:isRotatable()
                end
            },
            {
                text = "Pick Up",
                callback = function()
                    common.pickUp(painting.reference)
                end,
                showRequirements = function()
                    if painting.reference then
                        return true
                    end
                    return false
                end
            },
            {
                text = "Discard",
                callback = function()
                    tes3ui.showMessageMenu{
                        message = string.format("Are you sure you want to discard %s?", painting.item.name),
                        buttons = {
                            {
                                text = "Yes",
                                callback = function()
                                    if painting.reference then
                                        painting.reference:delete()
                                    else
                                        tes3.removeItem{
                                            reference = tes3.player,
                                            item = painting.item,
                                            itemData = painting.dataHolder,
                                            playSound = false,
                                        }
                                    end
                                    tes3.messageBox("You discard %s", painting.item.name)
                                    tes3.playSound{ sound = "scroll"}
                                end,
                            },
                        },
                        cancels = true
                    }
                end,
                showRequirements = function()
                    local canvasConfig = painting:getCanvasConfig()
                    if not (canvasConfig and canvasConfig.requiresEasel) then
                        return true
                    end
                    return false
                end
            },
        },
        cancels = true
    }
end

Activator.registerActivator{
    onActivate = activate,
    isActivatorItem = function(e)
        if e.target and tes3ui.menuMode() then
            logger:debug("Menu mode, skip")
            return false
        end
        local painting = Painting:new{
            reference = e.target,
            item = e.item,
            itemData = e.itemData,
        }
        return painting:isCanvas()
            and ( painting:hasPaintingData())
    end
}