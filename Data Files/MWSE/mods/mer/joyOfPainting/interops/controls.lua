--[[
    Control Definitions for Joy of Painting

    This file defines all shader controls using the Control class system.
    Controls are organized by category for easier maintenance.
]]

local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local Controls = require("mer.joyOfPainting.items.Control")

-- Helper function for distortion strength calculation
local function getDistortionStrength(paintingSkill, artStyle)
    paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill)
    local max = artStyle.maxDetailSkill
    return math.max(0, math.remap(paintingSkill,
        config.skillPaintEffect.MIN_SKILL, max,
        0.1, 0.0
    ))
end

---@type JOP.Control[]
local controls = {

    -- ===== ADJUSTER CONTROLS =====

    Controls.CalculatedControl:new{
        id = "adjusterOffsetSaturation",
        uniform = "saturationOffset",
        shader = "jop_adjuster",
        calculate = function (_, artStyle)
            return ({
                pencil = 0.5,
                watercolor = 0.5,
            })[artStyle.paintType.id] or 0
        end
    },

    Controls.SliderControl:new{
        id = "brightness",
        uniform = "brightness",
        shader = "jop_adjuster",
        name = "Brightness",
        sliderDefault = 50,
        shaderMin = -0.2,
        shaderMax = 0.2,
    },

    Controls.SliderControl:new{
        id = "contrast",
        uniform = "contrast",
        shader = "jop_adjuster",
        name = "Contrast",
        sliderDefault = 50,
        shaderMin = 0.01,
        shaderMax = 2.01,
    },

    Controls.SliderControl:new{
        id = "saturation",
        uniform = "saturation",
        shader = "jop_adjuster",
        name = "Saturation",
        sliderDefault = 0,
        shaderMin = 0.0,
        shaderMax = 5.0,
        defaultValue = 0.0,
    },

    Controls.SliderControl:new{
        id = "hue",
        uniform = "hue",
        shader = "jop_adjuster",
        name = "Hue",
        sliderDefault = 0,
        shaderMin = 0.0,
        shaderMax = 2.0,
        defaultValue = 0.0,
    },

    -- ===== OUTLINE CONTROLS =====

    Controls.SliderControl:new{
        id = "maxDistance",
        uniform = "maxDistance",
        shader = "jop_outline",
        name = "Max Distance",
        sliderDefault = 50,
        shaderMin = 100,
        shaderMax = 200000,
    },

    Controls.SliderControl:new{
        id = "outlineDetail",
        uniform = "lineTest",
        shader = "jop_outline",
        name = "Detail",
        sliderDefault = 50,
        sliderMin = 0,
        sliderMax = 100,
        shaderMin = 70.0,
        shaderMax = 10.0,
    },

    Controls.SliderControl:new{
        id = "outlineThicknessPencil",
        uniform = "outlineThickness",
        shader = "jop_outline",
        name = "Outline Thickness",
        sliderDefault = 3,
        sliderMin = 1,
        sliderMax = 10,
        shaderMin = 2.0,
        shaderMax = 8.0,
    },

    Controls.SliderControl:new{
        id = "outlineThicknessCharcoal",
        uniform = "outlineThickness",
        shader = "jop_outline",
        name = "Outline Thickness",
        sliderDefault = 0,
        sliderMin = 0,
        sliderMax = 10,
        shaderMin = 0.0,
        shaderMax = 8.0,
    },

    Controls.SliderControl:new{
        id = "outlineThicknessInk",
        uniform = "outlineThickness",
        shader = "jop_outline",
        name = "Outline Thickness",
        sliderDefault = 3,
        sliderMin = 1,
        sliderMax = 10,
        shaderMin = 1.0,
        shaderMax = 8.0,
    },

    Controls.CalculatedControl:new{
        id = "outlineDarkness",
        uniform = "lineDarkMulti",
        shader = "jop_outline",
        calculate = function(_, artStyle)
            return ({
                pencil = 0.1,
                watercolor = 0.3,
            })[artStyle.paintType.id]  or 0.05
        end
    },

    Controls.SliderControl:new{
        name = "Shadow",
        id = "shadow",
        uniform = "shadow",
        shader = "jop_outline",
        sliderDefault = 0,
        sliderMin = 0,
        sliderMax = 100,
        shaderMin = 0.0,
        shaderMax = 0.4,
    },

    Controls.CalculatedControl:new{
        id = "colorPencilTimeOffsetMulti",
        uniform = "timeOffsetMulti",
        shader = "jop_outline",
        calculate = function(_, artStyle)
            return ({
                pencil = 40,
            })[artStyle.paintType.id] or 0
        end
    },

    -- ===== HATCH CONTROLS =====

    Controls.CalculatedControl:new{
        id = "hatchSize",
        uniform = "hatchSize",
        shader = "jop_hatch",
        calculate = function(paintingSkill, artStyle)
            paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill)
            return math.remap(paintingSkill,
                config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                0.18, 0.15
            )
        end
    },

    Controls.SliderControl:new{
        id = "distanceHatch",
        uniform = "fogDistance",
        shader = "jop_hatch",
        name = "Fog",
        sliderDefault = 100,
        shaderMin = 0,
        shaderMax = 250,
    },

    -- ===== COMPOSITE CONTROLS =====

    Controls.CalculatedControl:new{
        id = "compositeBlacken",
        uniform = "doBlackenImage",
        shader = "jop_composite",
        calculate = function(_, artStyle)
            return({
                charcoal = 1,
                ink = 1
            })[artStyle.paintType.id] or 0
        end
    },

    Controls.SliderControl:new{
        id = "transparency",
        uniform = "compositeStrength",
        shader = "jop_composite",
        name = "Transparency",
        sliderDefault = 50,
        shaderMin = 0.0,
        shaderMax = 1.0,
    },

    Controls.CalculatedControl:new{
        id = "charcoalCompositeStrength",
        uniform = "compositeStrength",
        shader = "jop_composite",
        calculate = function(_)
            return 2
        end
    },

    Controls.CalculatedControl:new{
        id = "inkCompositeStrength",
        uniform = "compositeStrength",
        shader = "jop_composite",
        calculate = function(_)
            return 1
        end
    },

    Controls.SliderControl:new{
        id = "watercolorTransparency",
        uniform = "compositeStrength",
        shader = "jop_composite",
        name = "Transparency",
        sliderDefault = 10,
        shaderMin = 0.2,
        shaderMax = 1.0,
    },

    Controls.SliderControl:new{
        id = "oilTransparency",
        uniform = "compositeStrength",
        shader = "jop_composite",
        name = "Transparency",
        sliderDefault = 10,
        shaderMin = 0.1,
        shaderMax = 0.5,
    },

    Controls.CalculatedControl:new{
        id = "oilComposite",
        uniform = "compositeStrength",
        shader = "jop_composite",
        calculate = function(_)
            return 0.05
        end
    },

    Controls.CalculatedControl:new{
        id = "pastelComposite",
        uniform = "compositeStrength",
        shader = "jop_composite",
        calculate = function(_)
            return 0.0
        end
    },

    Controls.SliderControl:new{
        id = "compositeFogDistance",
        uniform = "fogDistance",
        shader = "jop_composite",
        name = "Fog Distance",
        shaderMin = 8,
        shaderMax = 250,
        defaultValue = 250,
    },

    Controls.ToggleControl:new{
        id = "compositeFogEnable",
        uniform = "fogDistance",
        name = "Enable Sky",
        shader = "jop_composite",
        shaderMin = 249,
        shaderMax = 250,
        defaultValue = 250,
    },

    Controls.CalculatedControl:new{
        id = "pencilStrength",
        uniform = "hatchStrength",
        shader = "jop_composite",
        name = "Pencil Strength",
        calculate = function(_, artStyle)
            local strengths = {
                pencil = 0.4,
            }
            return strengths[artStyle.paintType.id] or 0
        end
    },

    Controls.CalculatedControl:new{
        id = "pencilScale",
        uniform = "hatchSize",
        shader = "jop_composite",
        calculate = function(paintingSkill, artStyle)
            paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, 100)
            return math.remap(paintingSkill,
                config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                1.1, 0.8
            )
        end
    },

    Controls.CalculatedControl:new{
        id = "vignette",
        uniform = "maskIndex",
        shader = "jop_composite",
        calculate = function(_, artStyle)
            return ({
                pencil = 1,
                ink = 1,
                charcoal = 2,
                watercolor = 3,
                oil = 4,
                pastel = 5,
            })[artStyle.paintType.id] or 0
        end
    },

    Controls.ToggleControl:new{
        id = "enableVignette",
        uniform = "maskEnabled",
        shader = "jop_composite",
        name = "Border",
        shaderMin = 0,
        shaderMax = 1,
        defaultValue = 1,  -- Enable by default
    },

    -- ===== DISTORTION CONTROLS =====

    Controls.CalculatedControl:new{
        id = "distortionStrength",
        uniform = "distortionStrength",
        shader = "jop_distort",
        calculate = getDistortionStrength,
    },

    Controls.CalculatedControl:new{
        id = "outlineDistortionStrength",
        uniform = "distortionStrength",
        shader = "jop_outline",
        calculate = getDistortionStrength,
    },

    Controls.CalculatedControl:new{
        id = "hatchDistortionStrength",
        uniform = "distortionStrength",
        shader = "jop_hatch",
        calculate = getDistortionStrength
    },

    Controls.CalculatedControl:new{
        id = "compositeDistortionStrength",
        uniform = "distortionStrength",
        shader = "jop_composite",
        calculate = getDistortionStrength
    },

    Controls.CalculatedControl:new{
        id = "fogColorDistortionStrength",
        uniform = "distortionStrength",
        shader = "jop_fog_color",
        calculate = getDistortionStrength
    },

    -- ===== KUWAHARA (DETAIL) CONTROLS =====

    Controls.CalculatedControl:new{
        id = "brushSize",
        uniform = "radius",
        shader = "jop_kuwahara",
        calculate = function(paintingSkill, artStyle)
            paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill)
            return math.remap(paintingSkill,
                config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                (artStyle.maxBrushSize or 0), (artStyle.minBrushSize or 0)
            )
        end
    },

    Controls.CalculatedControl:new{
        id = "kuwaharaBlur",
        uniform = "blur_strength",
        shader = "jop_kuwahara",
        calculate = function(paintingSkill, artStyle)
            paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill)
            local maxBlur = (artStyle.maxBrushSize or 0) * 0.1
            return math.remap(paintingSkill,
                config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                 maxBlur, 0
            )
        end
    },

    -- ===== FOG CONTROLS =====

    Controls.SliderControl:new{
        id = "distanceColor",
        uniform = "distance",
        shader = "jop_fog_color",
        name = "Fog",
        sliderDefault = 100,
        shaderMin = 8,
        shaderMax = 250,
    },

    -- ===== INK CONTROLS =====

    Controls.SliderControl:new{
        id = "detail",
        uniform = "sensitivity",
        shader = "jop_ink",
        name = "Detail",
        sliderDefault = 50,
        shaderMin = 1,
        shaderMax = 40,
    },

    Controls.SliderControl:new{
        id = "inkDistance",
        uniform = "distance",
        shader = "jop_ink",
        name = "Fog",
        sliderDefault = 100,
        shaderMin = 8,
        shaderMax = 250,
    },

    -- ===== BLACK & WHITE CONTROLS =====

    Controls.SliderControl:new{
        id = "threshold",
        uniform = "threshold",
        shader = "jop_blackwhite",
        name = "Threshold",
        sliderDefault = 50,
        shaderMin = 0.01,
        shaderMax = 2.9,
    },

    -- ===== WATERCOLOR CONTROLS =====

    Controls.SliderControl:new{
        id = "watercolorLut",
        uniform = "selectedLut",
        shader = "jop_watercolor",
        name = "Color Palette",
        sliderDefault = 1,
        sliderMin = 1,
        sliderMax = 10,
        shaderMin = 1,
        shaderMax = 10,
    },

    -- ===== OIL CONTROLS =====

    Controls.CalculatedControl:new{
        id = "hatchStrength",
        uniform = "hatchStrength",
        shader = "jop_oil",
        calculate = function(_, _)
            return 0.2
        end
    },

    Controls.CalculatedControl:new{
        id = "canvasStrengthOil",
        uniform = "canvas_strength",
        shader = "jop_splash",
        calculate = function()
            return 0.2
        end
    },

    -- ===== CHARCOAL CONTROLS =====

    Controls.CalculatedControl:new{
        id = "charcoalHatchSize",
        uniform = "hatchSize",
        shader = "jop_charcoal",
        calculate = function(paintingSkill, artStyle)
            paintingSkill = math.clamp(paintingSkill, config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill)
            return math.remap(paintingSkill,
                config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                1.1, 0.8
            )
        end
    },

    -- ===== QUANTIZE CONTROLS =====

    Controls.CalculatedControl:new{
        id = "quantizeHueLevels",
        uniform = "hueLevels",
        shader = "jop_quantize",
        calculate = function(_, artStyle)
            return ({
                watercolor = 24,
                oil = 36,
                pastel = 20,
            })[artStyle.paintType.id] or 0
        end
    },

    Controls.CalculatedControl:new{
        id = "quantizeLuminosityLevels",
        uniform = "luminosityLevels",
        shader = "jop_quantize",
        calculate = function(_, artStyle)
            return ({
                watercolor = 20,
                oil = 36,
                pastel = 26,
            })[artStyle.paintType.id] or 0
        end
    },

    -- ===== SHARPEN CONTROLS =====

    Controls.CalculatedControl:new{
        id = "sharpenStrength",
        uniform = "sharpen_strength",
        shader = "jop_sharpen",
        calculate = function(paintingSkill, artStyle)
            return ({
                ink = math.clamp(math.remap(paintingSkill,
                    config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                    0, 10
                ), config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill),
                charcoal = math.clamp(math.remap(paintingSkill,
                    config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill,
                    0, 5
                ), config.skillPaintEffect.MIN_SKILL, artStyle.maxDetailSkill),
                pastel = 10,
                pencil = 5,
            })[artStyle.paintType.id] or 0
        end
    },

    -- ===== DEPTH OF FIELD CONTROLS =====

    Controls.SliderControl:new{
        id = "depthOfFieldStrength",
        uniform = "blur_strength",
        shader = "jop_dof",
        name = "Depth of Field",
        sliderDefault = 0,
        sliderMin = 0,
        sliderMax = 100,
        shaderMin = 0.0,
        shaderMax = 3.0,
    },

    -- ===== LUT (PALETTE) CONTROLS =====

    Controls.SliderControl:new{
        id = "selectPalette",
        uniform = "selectedLut",
        shader = "jop_lut",
        name = "Color Palette",
        sliderDefault = 1,
        sliderMin = 1,
        sliderMax = 10,
        shaderMin = 1,
        shaderMax = 10,
    }
}

-- Register all controls
event.register(tes3.event.initialized, function()
    for _, control in ipairs(controls) do
        Controls.registerControl(control)
    end
end)

return controls
