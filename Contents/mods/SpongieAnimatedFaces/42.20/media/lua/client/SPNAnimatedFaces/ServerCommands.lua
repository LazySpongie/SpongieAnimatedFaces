
local function onServerCommand(module, command, args)
	if module ~= "SPNAnimatedFaces"  then return end

    if command == "OnClothingUpdated" then
        local player = getPlayer()
        local item = player:getWornItem(SPNAnimatedFaces.EyeBlink)
        if item then
            print(item:getVisual():getBaseTexture())
        end
        player:resetModelNextFrame()
        triggerEvent("OnClothingUpdated", player)
    end
end

Events.OnServerCommand.Add(onServerCommand)
