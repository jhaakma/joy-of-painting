local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("Control")
local Control = require("mer.joyOfPainting.items.Control.Control")

---@class JOP.ToggleControl.params : JOP.Control.params
---@field shaderMin? number The value when toggle is off (default: 0)
---@field shaderMax? number The value when toggle is on (default: 1)

---@class JOP.ToggleControl : JOP.Control, JOP.ToggleControl.params
local ToggleControl = setmetatable({
    classname = "ToggleControl"
}, { __index = Control })
ToggleControl.__index = ToggleControl

---Create a new ToggleControl
---@param e JOP.ToggleControl.params
---@return JOP.ToggleControl
function ToggleControl:new(e)
    local control = Control.new(self, e) --[[@as JOP.ToggleControl]]
    setmetatable(control, self)

    ---@cast control JOP.ToggleControl
    control.shaderMin = e.shaderMin or 0
    control.shaderMax = e.shaderMax or 1

    return control
end

---Ensure the persistent value is initialized
function ToggleControl:ensureInitialized()
    if config.persistent[self.id] == nil then
        config.persistent[self.id] = (self.defaultValue and self.defaultValue > 0) and true or false
    end
end

---Get value as 0 or 1, mapped to shader range
---@param photoMenu JOP.PhotoMenu
---@return number
function ToggleControl:getValue(photoMenu)
    self:ensureInitialized()
    local toggleValue = config.persistent[self.id]
    -- Handle both boolean (from mcm.createOnOffButton) and number storage
    local isEnabled = false
    if type(toggleValue) == "boolean" then
        isEnabled = toggleValue
    elseif type(toggleValue) == "number" then
        isEnabled = toggleValue > 0
    end

    if isEnabled then
        return self.shaderMax
    else
        return self.shaderMin
    end
end

---Create toggle button UI
---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement
function ToggleControl:createUI(parent, photoMenu)
    logger:debug("Creating toggle for %s", self.id)
    self:ensureInitialized()

    local button = mwse.mcm.createOnOffButton(parent, {
        label = self.name or self.id,
        variable = mwse.mcm.createTableVariable {
            id = self.id,
            table = config.persistent
        }
    })

    button.callback = function()
        self:setShaderValue(photoMenu)
    end

    return button.elements.outerContainer
end

return ToggleControl
