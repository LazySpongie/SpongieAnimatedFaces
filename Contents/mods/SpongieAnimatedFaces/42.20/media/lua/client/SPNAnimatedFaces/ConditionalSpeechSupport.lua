if isServer() then return end

if not getActivatedMods():contains("Conditional-Speech") then return end


local ExpressionManager = require("SPNAnimatedFaces/ExpressionManager")
local ConditionalSpeech = require("ConditionalSpeech_Core")


local function onServerCommand(_module, _command, _data)
    if not ExpressionManager.EnableConditionalSpeech then return end

    if _module == "cndSpeech" and  _command == "addLineChatElement" then
        local player = getPlayerByOnlineID(_data.onlineID)
        if not player then return end
        
        local mouthFlaps = ExpressionManager.GetMouthFlapsFromText(_data.text)
        ExpressionManager.DoPlayerSpeech(player, mouthFlaps)
    end
end
Events.OnServerCommand.Add(onServerCommand)


local old_applyVolumetricColor_Say = ConditionalSpeech.applyVolumetricColor_Say
--- Blends speech color with gray on a scale with volume. This is called with in ConditionalSpeech.Speech.
---@param player IsoGameCharacter | IsoPlayer
function ConditionalSpeech.applyVolumetricColor_Say(player, text, vol)
    if not ExpressionManager.EnableConditionalSpeech then return end
	if not player or not text then return end

    old_applyVolumetricColor_Say(player, text, vol)

	if not isClient() and not isServer() then
        local mouthFlaps = ExpressionManager.GetMouthFlapsFromText(text)
        ExpressionManager.DoPlayerSpeech(player, mouthFlaps)
	end
end