if isClient() then return end

local SPNCC_ENABLED = getActivatedMods():contains("SPNCC")
local SPNCC_Data
if SPNCC_ENABLED then
    ---@diagnostic disable-next-line: unresolved-require
    SPNCC_Data = require("CharacterCustomisation/SPNCC_Data")
end
local Logger = require("SPNAnimatedFaces/Logger")


local LocalExpressions = {}


LocalExpressions.EnableBlink = true
LocalExpressions.EnableMouth = true


local defaultBlinkLength = 0.5
local blinkLengthMax = 2
local blinkLengthMin = 0.1

local defaultBlinkGap = 5.0
local blinkGapMax = 10.0
local blinkGapMin = 2

local mouthMovementCooldown = 2.0

local getPlayersDelay = 5000
local playerUpdateDelay = 15

local shoutText = {
    "HEY!",
    "OVER HERE!",
    "HEY YOU!",
    "hey",
    "psst",
    "pssst!",
}

local voiceSounds = {
    ShoutHey = 0.25,
    ShoutMegaphoneHey = 0.25,
    WhisperHey = 0.15,
    PainFromBite = 0.25,
    PainFromScratch = 0.25,
    PainFromLacerate = 0.25,
    PainFromGlassCut = 0.25,
    PainFromFallLow = 0.25,
    PainFromFallHigh = 0.25,
    PainFromHitBlunt = 0.25,
    PainFromRunIntoWall = 0.25,
    DeathEaten = 3.0,
    PainMoodle = 0.25,
    SighBored = 0.25,
    SighReliefed = 0.25,
    SighSad = 0.25,
    Cough = 0.25,
}


---@class ExpressionData
---@field faceItem InventoryItem
---@field eyeItem InventoryItem
---@field mouthItem InventoryItem
---@field blink boolean
---@field mouthOpen boolean
---@field eyeTimer number
---@field mouthTimer number
---@field mouthIsAnimating boolean
---@field mouthFlaps integer
---@field isLocalPlayer boolean


---@type table<IsoPlayer, ExpressionData>
LocalExpressions.Players = {}

LocalExpressions.PlayersToRemove = {}

local timeSinceLastTick = 0.0
local getPlayersTimer = 0
local playerUpdateTimer = 0


-- ---@param message ChatMessage
-- ---@param id integer
-- function LocalExpressions.OnChatMessage(message, id)
--     if not LocalExpressions.EnableMouth then return end

--     -- Logger.Log("OnChatMessage")
--     local author = message:getAuthor()
--     id  = message:getChatID()
--     local text = message:getText()
    
--     local player = nil
--     local data = nil

--     if id == 4 or id == 5 then return end
--     for _player, _data in pairs(LocalExpressions.Players) do
--         if _player:getUsername() == author then
--             player = _player
--             data = _data
--             break
--         end
--     end
--     -- Logger.Log(player)
--     if not player then return end
    
--     data.mouthFlaps = 0
    
--     if id == 2 then
--         for i, shout in ipairs(shoutText) do
--             if string.match(text, shout) then
--                 return
--             end
--         end
--     end
--     text = text:gsub( "%W", "" )
--     local length = string.len(text)
--     data.mouthFlaps = math.floor((length/3)+0.5)
--     Logger.Log(data.mouthFlaps)
-- end


function LocalExpressions.OnTick()
    if not LocalExpressions.EnableBlink and not LocalExpressions.EnableMouth then return end
    LocalExpressions.UpdatePlayerList()
    LocalExpressions.UpdatePlayers()
end


function LocalExpressions.UpdatePlayerList()
    getPlayersTimer = getPlayersTimer - 1 
    if getPlayersTimer > 0 then return end
    getPlayersTimer = getPlayersDelay

    Logger.Log("LocalExpressions.UpdatePlayerList")
    -- TODO: handle unloaded players

    if isClient() then
        local players = getOnlinePlayers()
        for i = 0, players:size()-1, 1 do
            local player = players:get(i)
            LocalExpressions.GetOrCreateExpressionData(player)
        end
    else
        local player = getPlayer()
        LocalExpressions.GetOrCreateExpressionData(player)
    end
end


function LocalExpressions.UpdatePlayers()
    timeSinceLastTick = timeSinceLastTick + getGameTime():getTimeDelta()

    playerUpdateTimer = playerUpdateTimer - 1 
    if playerUpdateTimer > 0 then return end
    playerUpdateTimer = playerUpdateDelay

    for player, data in pairs(LocalExpressions.Players) do
        if player then
            LocalExpressions.DoPlayer(player)
        else
            Logger.LogError("player is nil")
        end
    end
    LocalExpressions.CleanupPlayers()
    timeSinceLastTick = 0
end


function LocalExpressions.CleanupPlayers()
    if #LocalExpressions.PlayersToRemove <= 0 then return end
    for i, player in ipairs(LocalExpressions.PlayersToRemove) do
        LocalExpressions.Players[player] = nil
    end
    LocalExpressions.PlayersToRemove = {}
end


---@param player IsoPlayer
function LocalExpressions.DoPlayer(player)
    local data = LocalExpressions.Players[player]
    if not player:isAlive() then 
        table.insert(LocalExpressions.PlayersToRemove, player)
        LocalExpressions.RemoveItems(player, data)
        return
    end

    -- if player:isLocalPlayer() then
    --     -- Logger.Log(player:getUsername() .. " " .. item:getFullType())
    --     local wornitems = player:getWornItems()
    --     for i = 0, wornitems:size()-1, 1 do
    --         Logger.Log(wornitems:get(i):getItem():getFullType())
    --     end
    -- end
    
    -- Logger.Log(player:getUsername())
    if not data.isLocalPlayer then
        local square = player:getSquare()
        if not square then
            Logger.Log("square doesnt exist")
            return
        end
        if not square:isCouldSee(0) then
            Logger.Log("player out of los")
            return
        end
    end
    LocalExpressions.DoBlink(player, data)
    LocalExpressions.DoMouth(player, data)
end


---@param player IsoPlayer
---@param data ExpressionData
function LocalExpressions.DoMouth(player, data)
    if not LocalExpressions.EnableMouth then return end
    if not data.mouthItem then return end

    if data.mouthTimer > 0 then 
        data.mouthTimer = data.mouthTimer - timeSinceLastTick
        return
    end

    local mouthWasOpen = data.mouthOpen
    data.mouthOpen = false
    
    local mouthOpenTime = 0.0

    data.mouthIsAnimating = data.mouthFlaps > 0
    if data.mouthIsAnimating then
        local time = 0.05
        data.mouthTimer = time
        if not mouthWasOpen then
            data.mouthFlaps = data.mouthFlaps - 1
            mouthOpenTime = time
        end
    else
        if mouthWasOpen then
            data.mouthTimer = mouthMovementCooldown
        else
            mouthOpenTime = LocalExpressions.IsPlayerMakingSound(player)
        end
    end

    if mouthOpenTime > 0.0 then
        data.mouthTimer = mouthOpenTime
        data.mouthOpen = true
    end

    if mouthWasOpen ~= data.mouthOpen then
        LocalExpressions.UpdateMouthVisual(player, data)
    end
end


---@param player IsoPlayer
function LocalExpressions.IsPlayerMakingSound(player)
    local prefix = player:getDescriptor():getVoicePrefix()
    local emitter = player:getEmitter()
    for sound, mouthTime in pairs(voiceSounds) do
        if emitter:isPlaying(prefix .. sound) then
            return mouthTime
        end
    end
    return 0.0
end


---@param player IsoPlayer
---@param data ExpressionData
function LocalExpressions.DoBlink(player, data)
    if not LocalExpressions.EnableBlink then return end
    if not data.eyeItem then return end


    data.eyeTimer = data.eyeTimer - timeSinceLastTick
    if data.eyeTimer > 0 then return end

    data.blink = not data.blink
    if data.blink then
        -- Logger.Log("Blink")
        data.eyeTimer = LocalExpressions.CalculateBlinkLength(player)
    else
        data.eyeTimer = LocalExpressions.CalculateBlinkGap(player)
    end

    -- might not work
    if player:isDeathDragDown() then
        Logger.Log("isDeathDragDown")
        data.blink = false
        data.eyeTimer = 2
    end

    if player:isAsleep() then
        data.blink = true
        data.eyeTimer = 2
    end

    LocalExpressions.UpdateEyeVisual(player, data)
end


---@param player IsoPlayer
---@param data ExpressionData
function LocalExpressions.UpdateEyeVisual(player, data)
    if data.blink then
        LocalExpressions.CopyBlood(data.eyeItem:getVisual(), player:getVisual(), BloodBodyPartType.Head)
        player:setWornItem(SPNAnimatedFaces.EyeBlink, data.eyeItem)
        sendClothing(player, data.eyeItem:getBodyLocation(), data.eyeItem)
    else
        player:removeWornItem(data.eyeItem)
        sendRemoveItemFromContainer(player:getInventory(), data.eyeItem)
    end

    LocalExpressions.SyncClothing(player)
end


---@param player IsoPlayer
---@param data ExpressionData
function LocalExpressions.UpdateMouthVisual(player, data)
    if data.mouthOpen then
        LocalExpressions.CopyBlood(data.mouthItem:getVisual(), player:getVisual(), BloodBodyPartType.Head)
        player:setWornItem(SPNAnimatedFaces.MouthOpen, data.mouthItem)
        sendClothing(player, data.mouthItem:getBodyLocation(), data.mouthItem)
    else
        player:removeWornItem(data.mouthItem)
        sendRemoveItemFromContainer(player:getInventory(), data.mouthItem)
    end

    LocalExpressions.SyncClothing(player)
end


---@param item ItemVisual
---@param body HumanVisual
---@param part BloodBodyPartType
function LocalExpressions.CopyBlood(item, body, part)
	item:setBlood(part, body:getBlood(part))
	item:setDirt(part, body:getDirt(part))
end


---@param player IsoPlayer
function LocalExpressions.CalculateBlinkLength(player)
    local stats = player:getStats()

    -- local health = player:getHealth() / 100
    local pain = stats:get(CharacterStat.PAIN) / 100
    local panic = stats:get(CharacterStat.PANIC) / 100
    local fatigue = stats:get(CharacterStat.FATIGUE)

    
    local length = defaultBlinkLength
    length = length - panic
    length = length + pain
    -- length = length + (fatigue / 2)
    if fatigue >= 0.6 then
        length = length + fatigue
    end

    length = math.max(length, blinkLengthMin)
    length = math.min(length, blinkLengthMax)

    -- Logger.Log(length)
    return length
end


---@param player IsoPlayer
function LocalExpressions.CalculateBlinkGap(player)
    local stats = player:getStats()

    -- local health = player:getHealth() / 100
    local pain = (stats:get(CharacterStat.PAIN) / 100) * blinkGapMax
    local panic = (stats:get(CharacterStat.PANIC) / 100) * blinkGapMax
    local fatigue = stats:get(CharacterStat.FATIGUE) * blinkGapMax

    local length = defaultBlinkGap
    length = length + (panic / 2)
    -- length = length - (pain / 4)
    if fatigue >= 0.6 * blinkGapMax then
        length = length - (fatigue / 2)
    end

    length = math.max(length, blinkGapMin)
    length = math.min(length, blinkGapMax)

    -- Logger.Log(length)
    return length
end


---@param player IsoPlayer
function LocalExpressions.GetOrCreateExpressionData(player)
    -- Logger.Log("GetOrCreateExpressionData")

    local data = LocalExpressions.Players[player]
    if data then 
        if data.faceItem ~= player:getWornItem(SPNAnimatedFaces.Face) then
            LocalExpressions.CreateItems(player, data)
        end
        return nil 
    end

    data = {
        faceItem = nil,
        blinkTimer = 5,
        eyeItem = nil, 
        mouthItem = nil, 
        eyeTimer = 0.0,
        mouthTimer = 0.0,
        blink = false, 
        mouthOpen = false,
        mouthIsAnimating = false,
        mouthFlaps = 0,
        isLocalPlayer = player == getPlayer()
    }
    LocalExpressions.Players[player] = data

    LocalExpressions.CreateItems(player, data)
    return data
end


---@param player IsoPlayer
---@param data ExpressionData
function LocalExpressions.CreateItems(player, data)
    data.eyeItem = nil
    data.mouthItem = nil
    local blinkName = player:isFemale() and "Base.F_Default_Blink" or "Base.M_Default_Blink" 
    local mouthName = player:isFemale() and "Base.F_Default_Mouth" or "Base.M_Default_Mouth" 
    local skintone = 0
    if SPNCC_ENABLED then
        ---@diagnostic disable-next-line: undefined-global
        data.faceItem = player:getWornItem(SPNCC.ItemBodyLocation.Face)
        if data.faceItem then 
            local name = data.faceItem:getFullType()
            blinkName = SPNCC_Data.EyeBlink[name]
            mouthName = SPNCC_Data.MouthOpen[name]
            skintone = data.faceItem:getVisual():getBaseTexture()
        end
    end
    if blinkName then
        Logger.Log("created blink item")
        data.eyeItem = instanceItem(blinkName)
        data.eyeItem:getVisual():setBaseTexture(skintone)
    end
    if mouthName then
        Logger.Log("created mouth item")
        data.mouthItem = instanceItem(mouthName)
        data.eyeItem:getVisual():setBaseTexture(skintone)
    end
end


function LocalExpressions.RemoveItems(player, data)
    player:removeWornItem(data.eyeItem)
    player:removeWornItem(data.mouthItem)
end


---@param player IsoPlayer
function LocalExpressions.SyncClothing(player)
	if isServer() then
        sendServerCommand("SPNAnimatedFaces", "OnClothingUpdated", {})
        return
    end
    player:resetModelNextFrame()
    triggerEvent("OnClothingUpdated", player)
end


-- function LocalExpressions.ApplyModOptions()
--     if LocalExpressions.EnableBlink and LocalExpressions.EnableMouth then return end
--     for player, data in pairs(LocalExpressions.Players) do
--         LocalExpressions.RemoveItems(player, data)
--     end
--     LocalExpressions.Players = {}
-- end


-- Events.OnAddMessage.Add(LocalExpressions.OnChatMessage)
Events.OnTick.Add(LocalExpressions.OnTick)


return LocalExpressions