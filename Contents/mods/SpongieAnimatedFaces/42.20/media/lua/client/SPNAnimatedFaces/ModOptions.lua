if isServer() then return end

local options = PZAPI.ModOptions:create("SPNAnimatedFaces_ModOptions",getText("IGUI_SPNAnimatedFaces_ModOptions"))

local EnableBlink = options:addTickBox("SPN_EnableBlink",getText("IGUI_SPN_EnableBlink"), true)
local EnableMouth = options:addTickBox("SPN_EnableMouth",getText("IGUI_SPN_EnableMouth"), true)
local EnableOtherPlayers = options:addTickBox("SPN_EnableOtherPlayers",getText("IGUI_SPN_EnableOtherPlayers"), true)
local BlinkOnUnsupportedFaces = options:addTickBox("SPN_BlinkOnUnsupportedFaces",getText("IGUI_SPN_BlinkOnUnsupportedFaces"), true)
local MouthOnUnsupportedFaces = options:addTickBox("SPN_MouthOnUnsupportedFaces",getText("IGUI_SPN_MouthOnUnsupportedFaces"), true)
-- local EnableVoiceChat = options:addTickBox("SPN_EnableVoiceChat",getText("IGUI_SPN_EnableVoiceChat"), true)

local function applySettings()
    local ExpressionManager = require("SPNAnimatedFaces/ExpressionManager")
    
    ExpressionManager.EnableBlink = EnableBlink:getValue()
    ExpressionManager.EnableMouth = EnableMouth:getValue()
    ExpressionManager.EnableOtherPlayers = EnableOtherPlayers:getValue()
    ExpressionManager.BlinkOnUnsupportedFaces = BlinkOnUnsupportedFaces:getValue()
    ExpressionManager.MouthOnUnsupportedFaces = MouthOnUnsupportedFaces:getValue()
    ExpressionManager.ApplyModOptions()
end

options.apply = applySettings


Events.OnInitGlobalModData.Add(applySettings)