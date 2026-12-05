local common = require("mer.joyOfPainting.common")
local logger = common.createLogger("Control")
local Control = require("mer.joyOfPainting.items.Control.Control")
local ShaderService = require("mer.joyOfPainting.services.ShaderService")

---@class JOP.ConditionalControl.params : JOP.Control.params
---@field control JOP.Control The wrapped control
---@field condition fun(photoMenu: JOP.PhotoMenu): boolean Condition to check if control should be active

---@class JOP.ConditionalControl : JOP.Control
---@field control JOP.Control
---@field condition fun(photoMenu: JOP.PhotoMenu): boolean
local ConditionalControl = setmetatable({
    classname = "ConditionalControl"
}, { __index = Control })
ConditionalControl.__index = ConditionalControl

---Create a control that only activates under certain conditions
---@param e JOP.ConditionalControl.params
---@return JOP.ConditionalControl
function ConditionalControl:new(e)
    logger:assert(e.control ~= nil, "control must be provided")
    logger:assert(type(e.condition) == "function", "condition must be a function")

    local control = Control.new(self, e) --[[@as JOP.ConditionalControl]]
    setmetatable(control, self)
    ---@cast control JOP.ConditionalControl
    control.control = e.control
    control.condition = e.condition

    return control
end

---@param photoMenu JOP.PhotoMenu
---@return number
function ConditionalControl:getValue(photoMenu)
    if self.condition(photoMenu) then
        return self.control:getValue(photoMenu)
    end
    return self.defaultValue or 0
end

---@param photoMenu JOP.PhotoMenu
function ConditionalControl:setShaderValue(photoMenu)
    if self.condition(photoMenu) then
        self.control:setShaderValue(photoMenu)
    elseif self.defaultValue then
        ShaderService.setUniform(self.shader, self.uniform, self.defaultValue)
    end
end

---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement?
function ConditionalControl:createUI(parent, photoMenu)
    if self.condition(photoMenu) then
        return self.control:createUI(parent, photoMenu)
    end
    return nil
end

return ConditionalControl
