--[[
    Control System for Joy of Painting

    This module provides a class-based control system for shader parameters,
    supporting composition, conditional display, and automatic value calculation.
]]

local Control = require("mer.joyOfPainting.items.Control.Control")
local SliderControl = require("mer.joyOfPainting.items.Control.SliderControl")
local CalculatedControl = require("mer.joyOfPainting.items.Control.CalculatedControl")
local CompositeControl = require("mer.joyOfPainting.items.Control.CompositeControl")
local ConditionalControl = require("mer.joyOfPainting.items.Control.ConditionalControl")
local ToggleControl = require("mer.joyOfPainting.items.Control.ToggleControl")

local common = require("mer.joyOfPainting.common")
local config = require("mer.joyOfPainting.config")
local logger = common.createLogger("ControlSystem")

---@class JOP.ControlSystem
local ControlSystem =  {
    Control = Control,
    SliderControl = SliderControl,
    CalculatedControl = CalculatedControl,
    CompositeControl = CompositeControl,
    ConditionalControl = ConditionalControl,
    ToggleControl = ToggleControl,

    ---Register a Control instance
    ---@param control JOP.Control
    registerControl = function(control)
        logger:assert(type(control.id) == "string", "id must be a string")
        logger:assert(control.classname and string.find(control.classname, "Control"), "Must be a Control instance")

        logger:debug("Registering control %s (%s)", control.id, control.classname)
        ---@diagnostic disable-next-line: assign-type-mismatch
        config.controls[control.id] = control
    end
}
return ControlSystem