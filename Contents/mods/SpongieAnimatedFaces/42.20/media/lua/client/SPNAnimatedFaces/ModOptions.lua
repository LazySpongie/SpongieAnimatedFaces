if isServer() then return end

local options = PZAPI.ModOptions:create("SPNAnimatedFaces_ModOptions",getText("IGUI_SPNAnimatedFaces_ModOptions"))

local EnableBlink = options:addTickBox("SPN_EnableBlink",getText("IGUI_SPN_EnableBlink"), true)
local EnableMouth = options:addTickBox("SPN_EnableMouth",getText("IGUI_SPN_EnableMouth"), true)
local EnableOtherPlayers = options:addTickBox("SPN_EnableOtherPlayers",getText("IGUI_SPN_EnableOtherPlayers"), true)
local SpeechLength = options:addSlider("SPN_SpeechLength", "IGUI_SPN_SpeechLength", 0.05, 0.15, 0.01, 0.13)
local EnableConditionalSpeech = options:addTickBox("SPN_EnableConditionalSpeech",getText("IGUI_SPN_EnableConditionalSpeech"), true)
local ViewpointDisableMoving = options:addTickBox("SPN_ViewpointDisableMoving",getText("IGUI_SPN_ViewpointDisableMoving"), false)
-- local EnableVoiceChat = options:addTickBox("SPN_EnableVoiceChat",getText("IGUI_SPN_EnableVoiceChat"), true)

local function applySettings()
    local ExpressionManager = require("SPNAnimatedFaces/ExpressionManager")
    
    ExpressionManager.EnableBlink = EnableBlink:getValue()
    ExpressionManager.EnableMouth = EnableMouth:getValue()
    ExpressionManager.EnableOtherPlayers = EnableOtherPlayers:getValue()
    ExpressionManager.SpeechLength = SpeechLength:getValue()
    ExpressionManager.EnableConditionalSpeech = EnableConditionalSpeech:getValue()
    ExpressionManager.ViewpointDisableMoving = ViewpointDisableMoving:getValue()
    ExpressionManager.ApplyModOptions()
end

options.apply = applySettings


Events.OnInitGlobalModData.Add(applySettings)