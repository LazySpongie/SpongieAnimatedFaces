if isServer() then return end

local options = PZAPI.ModOptions:create("SPNCC_ModOptions",getText("Sandbox_SPNCharacterCustomisation"))

local EnableBlink = options:addTickBox("SPNCC_EnableBlink",getText("IGUI_SPNCC_EnableBlink"), true)
local EnableMouth = options:addTickBox("SPNCC_EnableMouth",getText("IGUI_SPNCC_EnableMouth"), true)
-- local EnableVoiceChat = options:addSlider("SPNGore_GibTimer",getText("IGUI_SPNGore_GibTimer"), 0, 300, 1, 30)

local function applySettings()
    local LocalExpressions = require("CharacterCustomisation/Expressions/LocalExpressions")
    
    LocalExpressions.EnableBlink = EnableBlink:getValue()
    LocalExpressions.EnableMouth = EnableMouth:getValue()
    LocalExpressions.ApplyModOptions()
end

options.apply = applySettings


Events.OnInitGlobalModData.Add(applySettings)