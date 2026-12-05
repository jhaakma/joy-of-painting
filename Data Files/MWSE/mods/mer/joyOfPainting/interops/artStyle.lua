local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("artStyle")
local JoyOfPainting = require("mer.joyOfPainting")
local PaintService = require("mer.joyOfPainting.services.PaintService")

local excludedShaders = {
    ["Bloom Soft"] = true,
    ["Eye Adaptation (HDR)"] = true,
    ["mer_pixel"] = true,
    ["mer_kuwahara"] = true,
}
for shaderId in pairs(excludedShaders) do
    JoyOfPainting.ArtStyle.registerExcludedShader{ id = shaderId }
end


local whitelistShaders = {
    ["sunshafts.fx"] = true
}

--Exclude any shader that utilizes the depthframe texture
for filename in lfs.dir("Data Files/shaders/XEShaders/") do
    logger:debug("Checking %s", filename)
    local isShader = filename:sub(-3, -1) == ".fx"
    logger:debug("Is shader? %s", isShader)
    local isJopShader = filename:sub(1, 4) == "jop_"
    logger:debug("Is JOP shader? %s", isJopShader)
    if isShader and not isJopShader then
        logger:debug("Reading %s", filename)
        local path = "Data Files/shaders/XEShaders/" .. filename
        local file = io.open(path, "r") --[[@as file*]]
        local text = file:read("*all")
        file:close()
        if text:find("texture depthframe;") and not whitelistShaders[filename:lower()] then
            local shaderId = filename:sub(1, -4)
            logger:debug("Found depthframe, excluding %s", shaderId)
            JoyOfPainting.ArtStyle.registerExcludedShader{ id = shaderId }
        end
    end
end


---@type JOP.ArtStyle.shader[]
local shaders = {
    { id = "prescale", shaderId = "jop_prescale" },
    {
        id = "adjuster",
        shaderId = "jop_adjuster",
        defaultControls = {
            "adjusterOffsetSaturation",
        }
    },
    { id = "charcoalHatch", shaderId = "jop_charcoal", defaultControls = { "charcoalHatchSize" } },
    { id = "greyscale", shaderId = "jop_greyscale" },
    { id = "blackAndWhite", shaderId = "jop_blackwhite" },
    { id = "ink", shaderId = "jop_ink" },
    { id = "oil", shaderId = "jop_oil" },
    { id = "watercolor", shaderId = "jop_watercolor" },
    { id = "window", shaderId = "jop_window" },
    { id = "detail", shaderId = "jop_kuwahara", defaultControls = {"brushSize", "kuwaharaBlur"} },
    { id = "splash", shaderId = "jop_splash" },
    { id = "distort", shaderId = "jop_distort", defaultControls = {"distortionStrength"} },
    {
        id = "fogColor",
        shaderId = "jop_fog_color",
        defaultControls = {
            "distanceColor",
            "fogColorDistortionStrength",
        },
        defaultColorPickers = {
            "fogColor"
        }
    },
    {
        id = "outline",
        shaderId = "jop_outline",
        defaultControls = {
            "outlineDistortionStrength",
            "outlineDarkness",
            "shadow"
        }
    },
    {
        id = "composite",
        shaderId = "jop_composite",
        defaultControls = {
            "compositeBlacken",
            "compositeDistortionStrength",
            "compositeFogEnable",
            "pencilStrength",
            "pencilScale",
            "vignette",
        }
    },
    { id = "hatch", shaderId = "jop_hatch", defaultControls = { "hatchSize", "hatchDistortionStrength" } },
    { id = "mottle", shaderId = "jop_mottle" },
    { id = "quantize", shaderId = "jop_quantize", defaultControls = { "quantizeHueLevels", "quantizeLuminosityLevels"} },
    { id = "pastel", shaderId = "jop_pastel" },
    { id = "sharpen", shaderId = "jop_sharpen", defaultControls = { "sharpenStrength"} },
    { id = "depthOfField", shaderId = "jop_dof", defaultControls = { "depthOfFieldStrength"} },
    { id = "palette", shaderId = "jop_lut", defaultControls = { "selectPalette" } },
}

-- Control definitions have been moved to interops/controls.lua
require("mer.joyOfPainting.interops.controls")

---@type JOP.ArtStyle.colorPicker[]
local colorPickers = {
    {
        id = "fogColor",
        shader = "jop_fog_color",
        name = "Fog Color",
        uniform = "fogColor",
        defaultValue = { r = 1, g = 1, b = 1 },
    },
}

---@type JOP.ArtStyle.data[]
local artStyles = {
    {
        id = "Charcoal Drawing",
        name = "Charcoal Drawing",
        shaders = {
            -- "prescale",
            "adjuster",
            -- "sharpen",
            -- "greyscale",
            "outline",
            "detail",
            "adjuster",
            "charcoalHatch",
            "composite",
            "depthOfField",
        },
        controls = {
            "brightness",
            "contrast",
            "charcoalCompositeStrength",
            "outlineThicknessCharcoal",
            "enableVignette",
        },
        valueModifier = 1,
        paintType = "charcoal",
        maxDetailSkill = 30,
        minBrushSize = 2,
        maxBrushSize = 4,
        helpText = [[
Charcoal drawings work best with high contrast images against an empty background.

Use the fog setting to remove background elements and the threshold to adjust the contrast.
]]
    },
    {
        id = "Ink Sketch",
        name = "Ink Sketch",
        shaders = {
            -- "prescale",
            "detail",
            "ink",
            "adjuster",
            "composite",
            "outline",
            "hatch",
            "sharpen",
        },
        controls = {
            "brightness",
            "contrast",
            "inkCompositeStrength",
            "outlineThicknessInk",
            "enableVignette",
        },
        valueModifier = 1.5,
        paintType = "ink",
        maxDetailSkill = 40,
        minBrushSize = 0.5,
        maxBrushSize = 2,
        helpText = [[
Tip: Increase contrast for environmental sketches. Decrease contrast for faces.
]]
    },
    {
        id = "Pencil Drawing",
        name = "Pencil Drawing",
        shaders = {
            -- "prescale",
            "sharpen",
            "detail",
            "adjuster",
            "outline",
            "composite",
        },
        controls = {
            "brightness",
            "contrast",
            "saturation",
            "transparency",
            "colorPencilTimeOffsetMulti",
            "outlineThicknessPencil",
            "enableVignette",
        },
        valueModifier = 3,
        paintType = "pencil",
        maxDetailSkill = 55,
        minBrushSize = 0.5,
        maxBrushSize = 2,
        helpText = [[
The bright areas of the pencil drawing will be replaced with the background. Keep this in mind when preparing your scene, use the contrast/brightness settings to make sure any parts of the image you want to remain are below 50% brightness.
]]
    },
    {
        id = "Watercolor Painting",
        name = "Watercolor Painting",
        shaders = {
            -- "prescale",
            "detail",
            "watercolor",
            "adjuster",
            "fogColor",
            "composite",
            --"quantize",
            "mottle",
            "distort",
            "depthOfField",
            "palette",
        },
        controls = {
            "brightness",
            "contrast",
            "saturation",
            "watercolorTransparency",
            "enableVignette",
        },
        valueModifier = 4,
        animAlphaTexture = "Textures\\jop\\brush\\jop_paintingAlpha6.dds",
        paintType = "watercolor",
        --requiresEasel = true,
        maxDetailSkill = 50,
        minBrushSize = 2,
        maxBrushSize = 5,
        helpText = [[
Watercolor paintings have a limited color palette and thick brush strokes. They are good for making abstract and impressionist paintings.

Try replacing the background with the fog setting and changing the fog color to get interesting color combinations.
]]
    },
    {
        id = "Oil Painting",
        name = "Oil Painting",
        shaders = {
            -- "prescale",
            "detail",
            "oil",
            "splash",
            "adjuster",
            "composite",
            "fogColor",
            --"quantize",
            "distort",
            "depthOfField",
        },
        controls = {
            "brightness",
            "contrast",
            "saturation",
            "canvasStrengthOil",
            "distortionStrength",
            "hatchStrength",
            "oilComposite",
            "oilTransparency",
            "enableVignette",
        },
        valueModifier = 9,
        animAlphaTexture = "Textures\\jop\\brush\\jop_paintingAlpha6.dds",
        paintType = "oil",
        requiresEasel = true,
        maxDetailSkill = 60,
        minBrushSize = 2,
        maxBrushSize = 4,
        helpText = [[
Oil paintings require high skill before they start looking detailed.

Reduce contrast for a more matte look, or increase contrast to create more defined paint lines.
]]
    },

    {
        id = "Pastel Drawing",
        name = "Pastel Drawing",
        shaders = {
            -- "prescale",
            "detail",
            "adjuster",
            "composite",
            "fogColor",
            "pastel",
            "distort",
            "depthOfField",
        },
        controls = {
            "brightness",
            "contrast",
            "saturation",
            "pastelComposite",
            "distortionStrength",
            "enableVignette",
        },
        valueModifier = 5,
        animAlphaTexture = "Textures\\jop\\brush\\jop_paintingAlpha6.dds",
        paintType = "pastel",
        maxDetailSkill = 50,
        minBrushSize = 2,
        maxBrushSize = 5,
        helpText = [[
Pastel drawings are a good way to create a soft, dreamy look. They work best with high contrast images against an empty background.
]]
    }
}
event.register(tes3.event.initialized, function()
    for _, shader in ipairs(shaders) do
        JoyOfPainting.ArtStyle.registerShader(shader)
    end
    -- Controls are now registered in controls.lua
    for _, colorPicker in ipairs(colorPickers) do
        JoyOfPainting.ArtStyle.registerColorPicker(colorPicker)
    end
    for _, artStyle in ipairs(artStyles) do
        JoyOfPainting.ArtStyle.registerArtStyle(artStyle)
    end
    event.trigger("JoyOfPainting:ArtStyles")
end)