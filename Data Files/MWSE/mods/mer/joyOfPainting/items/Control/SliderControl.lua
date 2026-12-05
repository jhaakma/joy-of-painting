local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("Control")
local Control = require("mer.joyOfPainting.items.Control.Control")

---@class JOP.SliderControl.params : JOP.Control.params
---@field sliderDefault? number The default value for the slider
---@field sliderMin? number The minimum value for the slider
---@field sliderMax? number The maximum value for the slider
---@field shaderMin? number The minimum value for the shader variable
---@field shaderMax? number The maximum value for the shader variable

---@class JOP.SliderControl : JOP.Control, JOP.SliderControl.params
local SliderControl = setmetatable({
    classname = "SliderControl"
}, { __index = Control })
SliderControl.__index = SliderControl

---Create a new SliderControl
---@param e JOP.SliderControl.params
---@return JOP.SliderControl
function SliderControl:new(e)
    local control = Control.new(self, e) --[[@as JOP.SliderControl]]
    setmetatable(control, self)

    ---@cast control JOP.SliderControl
    control.sliderDefault = e.sliderDefault or 50
    control.sliderMin = e.sliderMin or 0
    control.sliderMax = e.sliderMax or 100
    control.shaderMin = e.shaderMin or 0
    control.shaderMax = e.shaderMax or 1

    return control
end

---Ensure the persistent value is initialized
function SliderControl:ensureInitialized()
    if config.persistent[self.id] == nil then
        config.persistent[self.id] = self.sliderDefault
    end
end

---Get value from slider, remapped to shader range
---@param photoMenu JOP.PhotoMenu
---@return number
function SliderControl:getValue(photoMenu)
    self:ensureInitialized()
    local sliderValue = config.persistent[self.id]
    return math.remap(sliderValue, self.sliderMin, self.sliderMax, self.shaderMin, self.shaderMax)
end

---Create slider UI
---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement
function SliderControl:createUI(parent, photoMenu)
    logger:debug("Creating slider for %s", self.id)
    self:ensureInitialized()

    local slider = mwse.mcm.createSlider(parent, {
        label = (self.name or self.id) .. ": %s",
        current = self.sliderDefault,
        min = self.sliderMin,
        max = self.sliderMax,
        step = 1,
        jump = math.ceil(self.sliderMax / 10),
        variable = mwse.mcm.createTableVariable {
            id = self.id,
            table = config.persistent
        }
    })

    slider.callback = function()
        self:setShaderValue(photoMenu)
    end

    return slider.elements.outerContainer
end

return SliderControl
