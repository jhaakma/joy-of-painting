local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("Control")
local ShaderService = require("mer.joyOfPainting.services.ShaderService")

---@class JOP.Control.params
---@field id string The id of the control
---@field uniform string The name of the external variable in the shader being manipulated
---@field shader string The shader to use for this control
---@field name? string The name of the control (shown in menu)
---@field defaultValue? number If set, this value will be reset when the photomenu is closed

---@class JOP.Control : JOP.Control.params
---@field classname string
local Control = {
    classname = "Control"
}
Control.__index = Control

---Create a new Control instance
---@param e JOP.Control.params
---@return JOP.Control
function Control:new(e)
    logger:assert(type(e.id) == "string", "id must be a string")
    logger:assert(type(e.shader) == "string", "shader must be a string")
    logger:assert(type(e.uniform) == "string", "uniform must be a string")

    local control = setmetatable(table.copy(e, {}), self) --[[@as JOP.Control]]
    logger:debug("Created control: %s", control.id)
    return control
end

---Get the current value for this control
---@param photoMenu JOP.PhotoMenu Context for getting skill, artStyle, canvas config
---@return number
function Control:getValue(photoMenu)
    error("Control:getValue() must be implemented by subclass")
end

---Set the shader uniform to the appropriate value
---@param photoMenu JOP.PhotoMenu
function Control:setShaderValue(photoMenu)
    local value = self:getValue(photoMenu)
    logger:debug("Setting %s.%s to %s", self.shader, self.uniform, value)
    ShaderService.setUniform(self.shader, self.uniform, value)
end

---Create UI element for this control
---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement?
function Control:createUI(parent, photoMenu)
    -- Base class has no UI
    return nil
end

---Reset this control to its default state
function Control:reset()
    if self.defaultValue then
        ShaderService.setUniform(self.shader, self.uniform, self.defaultValue)
    end
end

return Control
