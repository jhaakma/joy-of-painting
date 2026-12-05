local common = require("mer.joyOfPainting.common")
local logger = common.createLogger("Control")
local Control = require("mer.joyOfPainting.items.Control.Control")

---@class JOP.CompositeControl.params : JOP.Control.params
---@field controls JOP.Control[] Array of child controls

---@class JOP.CompositeControl : JOP.Control
---@field controls JOP.Control[]
local CompositeControl = setmetatable({
    classname = "CompositeControl"
}, { __index = Control })
CompositeControl.__index = CompositeControl

---Create a composite control that manages multiple child controls
---@param e JOP.CompositeControl.params
---@return JOP.CompositeControl
function CompositeControl:new(e)
    logger:assert(type(e.controls) == "table", "controls must be a table")

    local control = Control.new(self, e) --[[@as JOP.CompositeControl]]
    setmetatable(control, self)
    ---@cast control JOP.CompositeControl
    control.controls = e.controls

    return control
end

---Composite controls delegate to their first control for value
---@param photoMenu JOP.PhotoMenu
---@return number
function CompositeControl:getValue(photoMenu)
    if #self.controls > 0 then
        return self.controls[1]:getValue(photoMenu)
    end
    return 0
end

---Set shader values for all child controls
---@param photoMenu JOP.PhotoMenu
function CompositeControl:setShaderValue(photoMenu)
    for _, control in ipairs(self.controls) do
        control:setShaderValue(photoMenu)
    end
end

---Create UI for all child controls
---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement
function CompositeControl:createUI(parent, photoMenu)
    local container = parent:createBlock()
    container.flowDirection = "top_to_bottom"
    container.widthProportional = 1.0
    container.autoHeight = true

    if self.name then
        container:createLabel({ text = self.name })
    end

    for _, control in ipairs(self.controls) do
        control:createUI(container, photoMenu)
    end

    return container
end

---Reset all child controls
function CompositeControl:reset()
    for _, control in ipairs(self.controls) do
        control:reset()
    end
end

return CompositeControl
