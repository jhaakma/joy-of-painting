local common = require("mer.joyOfPainting.common")
local logger = common.createLogger("Control")
local Control = require("mer.joyOfPainting.items.Control.Control")
local SkillService = require("mer.joyOfPainting.services.SkillService")

---@class JOP.CalculatedControl.params : JOP.Control.params
---@field calculate fun(skillLevel: number, artStyle: JOP.ArtStyle, canvas: JOP.Canvas): number

---@class JOP.CalculatedControl : JOP.Control, JOP.CalculatedControl.params
local CalculatedControl = setmetatable({
    classname = "CalculatedControl"
}, { __index = Control })
CalculatedControl.__index = CalculatedControl

---Create a new CalculatedControl
---@param e JOP.CalculatedControl.params
---@return JOP.CalculatedControl
function CalculatedControl:new(e)
    logger:assert(type(e.calculate) == "function", "calculate must be a function")

    local control = Control.new(self, e) --[[@as JOP.CalculatedControl]]
    setmetatable(control, self)
    ---@cast control JOP.CalculatedControl
    control.calculate = e.calculate

    return control
end

---Calculate value based on skill, artStyle, and canvas
---@param photoMenu JOP.PhotoMenu
---@return number
function CalculatedControl:getValue(photoMenu)
    local paintingSkill = SkillService.getPaintingSkillLevel()
    local effectiveSkill = photoMenu.detailLevel or paintingSkill
    return self.calculate(effectiveSkill, photoMenu.artStyle, photoMenu.canvasConfig)
end

---Calculated controls don't create UI by default
---@param parent tes3uiElement
---@param photoMenu JOP.PhotoMenu
---@return tes3uiElement?
function CalculatedControl:createUI(parent, photoMenu)
    -- Could optionally create a read-only display
    return nil
end

return CalculatedControl
