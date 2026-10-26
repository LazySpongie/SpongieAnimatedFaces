
-- local Logger = require("SPNAnimatedFaces/Logger")
-- local Expressions_Server = require("SPNAnimatedFaces/Expressions_Server")


-- local function DoPlayerMouth(player, mouthFlaps)
--     local data = Expressions_Server.Players[player]
--     if not data then
--         Logger.LogError("PlayerMouth player not found")
--         return
--     end
--     Logger.Log("PlayerMouth " .. mouthFlaps)
--     data.mouthFlaps = mouthFlaps
-- end


-- local function onClientCommand(module, command, player, args)
-- 	if module ~= "SPNAnimatedFaces"  then return end

--     if command == "PlayerMouth" then
--         DoPlayerMouth(player, args.mouthFlaps)
--     end
-- end

-- Events.OnClientCommand.Add(onClientCommand)
