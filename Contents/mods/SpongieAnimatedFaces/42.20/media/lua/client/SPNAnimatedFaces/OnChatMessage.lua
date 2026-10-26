if isServer() then return end


local shoutText = {
    "HEY!",
    "OVER HERE!",
    "HEY YOU!",
    "hey",
    "psst",
    "pssst!",
}


---@param message ChatMessage
---@param id integer
local function OnChatMessage(message, id)
    -- Logger.Log("OnChatMessage")
    local player = getPlayer()
    local author = message:getAuthor()
    if author ~= player:getUsername() then return end
    
    id  = message:getChatID()
    local text = message:getText()
    
    if id == 2 then
        for i, shout in ipairs(shoutText) do
            if string.match(text, shout) then
                return
            end
        end
    end
    
    text = text:gsub( "%W", "" )
    local length = string.len(text)
    local mouthFlaps = math.floor((length/3)+0.5)
    sendClientCommand("SPNAnimatedFaces", "PlayerMouth", {mouthFlaps = mouthFlaps})
end

Events.OnAddMessage.Add(OnChatMessage)