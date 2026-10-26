-- if isServer() then return end

-- local options = PZAPI.ModOptions:create("SPNAnimatedFaces_ModOptions",getText("IGUI_SPNAnimatedFaces_ModOptions"))

-- local EnableBlink = options:addTickBox("SPN_EnableBlink",getText("IGUI_SPN_EnableBlink"), true)
-- local EnableMouth = options:addTickBox("SPN_EnableMouth",getText("IGUI_SPN_EnableMouth"), true)
-- -- local EnableVoiceChat = options:addSlider("SPNGore_GibTimer",getText("IGUI_SPNGore_GibTimer"), 0, 300, 1, 30)

-- local function applySettings()
--     local LocalExpressions = require("SPNAnimatedFaces/LocalExpressions")
    
--     LocalExpressions.EnableBlink = EnableBlink:getValue()
--     LocalExpressions.EnableMouth = EnableMouth:getValue()
--     LocalExpressions.ApplyModOptions()
-- end

-- options.apply = applySettings


-- Events.OnInitGlobalModData.Add(applySettings)