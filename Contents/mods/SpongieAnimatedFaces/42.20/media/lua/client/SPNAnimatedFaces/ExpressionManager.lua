if isServer() then return end

local SPNCC_ENABLED = getActivatedMods():contains("SPNCC")
local SPNCC_Data
if SPNCC_ENABLED then
    ---@diagnostic disable-next-line: unresolved-require
    SPNCC_Data = require("CharacterCustomisation/SPNCC_Data")
end
local Logger = require("SPNAnimatedFaces/Logger")


local ExpressionManager = {}


ExpressionManager.EnableBlink = true
ExpressionManager.EnableMouth = true


local defaultBlinkLength = 0.5
local blinkLengthMax = 2
local blinkLengthMin = 0.1

local defaultBlinkGap = 5.0
local blinkGapMax = 10.0
local blinkGapMin = 2

local getPlayersDelay = 10000
local playerUpdateDelay = 10

local voiceSounds = {
    ShoutHey = 0.35,
    ShoutMegaphoneHey = 0.35,
    WhisperHey = 0.35,

    PainFromBite = 0.35,
    PainFromScratch = 0.35,
    PainFromLacerate = 0.35,
    PainFromGlassCut = 0.35,
    PainFromFallLow = 0.35,
    PainFromFallHigh = 0.35,
    PainFromHitBlunt = 0.35,
    PainFromRunIntoWall = 0.35,

    JumpLow = 0.35,
    JumpHigh = 0.35,

    DeathFall = 3.0,
    DeathEaten = 3.0,

    PainMoodle = 0.35,
    SighBored = 0.35,
    SighReliefed = 0.35,
    SighSad = 0.35,
    Cough = 0.35,
}

local voiceCombatSounds = {
    MeleeShove = 0.35,
    MeleeAttack = 0.35,
    MeleeAttackHeavy = 0.35,
    MeleeStomp = 0.35,
    MeleeStab = 0.35,
    MeleeStabOnGround = 0.35,
}


---@class ExpressionData
---@field faceItem InventoryItem
---@field eyeItem InventoryItem
---@field mouthItem InventoryItem
---@field skintone integer
---@field blink boolean
---@field mouthOpen boolean
---@field eyeTimer number
---@field mouthTimer number
---@field mouthIsAnimating boolean
---@field mouthFlaps integer
---@field playerWasSilentLastTick boolean


---@type table<IsoPlayer, ExpressionData>
ExpressionManager.Players = {}

ExpressionManager.PlayersToRemove = {}

local timeSinceLastTick = 0.0
local getPlayersTimer = 0
local playerUpdateTimer = 0


function ExpressionManager.OnTick()
    if not ExpressionManager.EnableBlink and not ExpressionManager.EnableMouth then return end
    -- ExpressionManager.UpdatePlayerList()
    ExpressionManager.UpdatePlayers()
end


function ExpressionManager.UpdatePlayerList()
    getPlayersTimer = getPlayersTimer - 1 
    if getPlayersTimer > 0 then return end
    getPlayersTimer = getPlayersDelay

    Logger.Log("LocalExpressions.UpdatePlayerList")

    -- TODO: handle unloaded players

    if isClient() then
        local players = getOnlinePlayers()
        for i = 0, players:size()-1, 1 do
            local player = players:get(i)
            ExpressionManager.GetOrCreateExpressionData(player)
        end
    else
        local player = getPlayer()
        ExpressionManager.GetOrCreateExpressionData(player)
    end
end


function ExpressionManager.UpdatePlayers()
    timeSinceLastTick = timeSinceLastTick + getGameTime():getTimeDelta()

    playerUpdateTimer = playerUpdateTimer - 1 
    if playerUpdateTimer > 0 then return end
    playerUpdateTimer = playerUpdateDelay

    if isClient() then
        local players = getOnlinePlayers()
        if players:size() == 0 then return end
        for i = 0, players:size()-1, 1 do
            local player = players:get(currentPlayerIndex)
            ExpressionManager.GetOrCreateExpressionData(player)
            ExpressionManager.DoPlayer(player)
        end
    else
        local player = getPlayer()
        ExpressionManager.GetOrCreateExpressionData(player)
        ExpressionManager.DoPlayer(player)
    end
    timeSinceLastTick = 0
end


function ExpressionManager.CleanupPlayers()
    if #ExpressionManager.PlayersToRemove <= 0 then return end
    for i, player in ipairs(ExpressionManager.PlayersToRemove) do
        ExpressionManager.Players[player] = nil
    end
    ExpressionManager.PlayersToRemove = {}
end


---@param player IsoPlayer
function ExpressionManager.DoPlayer(player)
    -- if player == getPlayer() then return end
    local data = ExpressionManager.Players[player]
    if not player:isAlive() then 
        -- table.insert(ExpressionManager.PlayersToRemove, player)
        ExpressionManager.RemoveItems(player, data)
        return
    end

    -- Logger.Log(player)
    ExpressionManager.DoBlink(player, data)
    ExpressionManager.DoMouth(player, data)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.DoMouth(player, data)
    if not ExpressionManager.EnableMouth then return end
    if not data.mouthItem then return end

    if data.mouthTimer > 0 then 
        data.mouthTimer = data.mouthTimer - timeSinceLastTick
        return
    end

    local mouthWasOpenLastTick = data.mouthOpen
    data.mouthOpen = false
    
    local mouthOpenTime = 0.0

    data.mouthIsAnimating = data.mouthFlaps > 0
    if data.mouthIsAnimating then
        local time = 0.05
        data.mouthTimer = time
        if not mouthWasOpenLastTick then
            data.mouthFlaps = data.mouthFlaps - 1
            mouthOpenTime = time
        end
    else
        -- need to stop mouth from reacting to the same sound multiple times
        mouthOpenTime = ExpressionManager.IsPlayerMakingSound(player)
    end

    local canOpenMouth = data.mouthIsAnimating or data.playerWasSilentLastTick

    if mouthOpenTime > 0.0 and canOpenMouth then
        data.mouthTimer = mouthOpenTime
        data.mouthOpen = true
    end

    data.playerWasSilentLastTick = mouthOpenTime <= 0.0
    -- Logger.Log(data.playerWasSilentLastTick)

    if mouthWasOpenLastTick ~= data.mouthOpen then
        ExpressionManager.UpdateMouthVisual(player, data)
    end
end


---@param player IsoPlayer
function ExpressionManager.IsPlayerMakingSound(player)
    local prefix = player:getDescriptor():getVoicePrefix()
    local emitter = player:getEmitter()
    for sound, mouthTime in pairs(voiceSounds) do
        -- Logger.Log(sound)
        if emitter:isPlaying(prefix .. sound) then
            -- Logger.Log("sound playing")
            return mouthTime
        end
    end
    return 0.0
end


---@param player IsoPlayer
function ExpressionManager.IsPlayerMakingCombatSound(player)
    local prefix = player:getDescriptor():getVoicePrefix()
    local emitter = player:getEmitter()
    for sound, mouthTime in pairs(voiceCombatSounds) do
        if emitter:isPlaying(prefix .. sound) then
            return mouthTime
        end
    end
    return 0.0
end 


---@param player IsoPlayer
---@param weapon HandWeapon
function ExpressionManager.OnWeaponSwing(player, weapon)
    local data = ExpressionManager.Players[player]
    if not data then return end

    ExpressionManager.ForcePlayerEyes(player, 2.0, false)
    ExpressionManager.DoPlayerAttackMouth(player, weapon)
end


---@param player IsoPlayer
---@param data ExpressionData
---@param weapon HandWeapon
function ExpressionManager.DoPlayerAttackMouth(player, data, weapon)
    -- local time = LocalExpressions.IsPlayerMakingCombatSound(player)
    -- if time <= 0.0 then return end

    local stats = player:getStats()
    -- local anger = stats:get(CharacterStat.ANGER) > 0.5 and 1 or 0

    local panicStat = stats:get(CharacterStat.PANIC)
    local panic = panicStat > 50 and 1 or 0
    local panic2 = panicStat > 75 and 10 or 0

    local pain = stats:get(CharacterStat.PAIN) > 50 and 1 or 0
    local stress = stats:get(CharacterStat.STRESS) > 0.5 and 1 or 0

    -- local isDesperate = panic or anger or tired or pain
    -- if not isDesperate then return end
    local gun = (not player:isShoving()) and weapon and weapon:isAimedFirearm()

    local time = gun and 0.75 or 0.5
    
    local roll = 0
    if gun then
        time = weapon:getSwingTime() + 0.2
        roll = 0 + ((panic2 + pain + stress) * 10)
    else
        roll = 1 + ((panic + panic2 + pain + stress) * 2)
    end

    -- Logger.Log(roll)
    if ZombRand(21) > roll then return end

    ExpressionManager.ForcePlayerMouth(player, time, true)
end


---@param player IsoPlayer
---@param time number
---@param open boolean
function ExpressionManager.ForcePlayerMouth(player, time, open)
    local data = ExpressionManager.Players[player]
    if not data then return end
    -- Logger.Log("forcing player mouth state")
    local oldOpen = data.mouthOpen
    data.mouthOpen = open
    data.mouthTimer = time

    if oldOpen ~= data.mouthOpen then
        ExpressionManager.UpdateMouthVisual(player, data)
    end
end


---@param player IsoPlayer
---@param time number
---@param blink boolean
function ExpressionManager.ForcePlayerEyes(player, time, blink)
    local data = ExpressionManager.Players[player]
    if not data then return end
    -- Logger.Log("forcing player eye state")
    local oldBlink = data.blink
    data.blink = blink
    data.eyeTimer = time

    if oldBlink ~= data.blink then
        ExpressionManager.UpdateEyeVisual(player, data)
    end
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.DoBlink(player, data)
    if not ExpressionManager.EnableBlink then return end
    if not data.eyeItem then return end


    data.eyeTimer = data.eyeTimer - timeSinceLastTick
    if data.eyeTimer > 0 then return end

    data.blink = not data.blink
    if data.blink then
        -- Logger.Log("Blink")
        data.eyeTimer = ExpressionManager.CalculateBlinkLength(player)
    else
        data.eyeTimer = ExpressionManager.CalculateBlinkGap(player)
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

    ExpressionManager.UpdateEyeVisual(player, data)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.UpdateEyeVisual(player, data)
    if data.blink then
        -- Logger.Log("eyes closed")

        ExpressionManager.CopyBlood(data.eyeItem:getVisual(), player:getVisual(), BloodBodyPartType.Head)
        data.eyeItem:getVisual():setBaseTexture(data.skintone)
        -- data.eyeItem:synchWithVisual()
        Logger.Log(player:getUsername())
        player:getWornItems():setItem(SPNAnimatedFaces.EyeBlink, data.eyeItem)
        -- player:setWornItem(SPNAnimatedFaces.EyeBlink, data.eyeItem)
        Logger.Log(player:getWornItem(SPNAnimatedFaces.EyeBlink):getFullType())
        -- sendClothing(player, data.eyeItem:getBodyLocation(), data.eyeItem)
    else
        -- Logger.Log("eyes open")
        player:removeWornItem(data.eyeItem)
        -- sendRemoveItemFromContainer(player:getInventory(), data.eyeItem)
    end

    ExpressionManager.SyncClothing(player)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.UpdateMouthVisual(player, data)
    if data.mouthOpen then
        -- Logger.Log("mouth open")

        ExpressionManager.CopyBlood(data.mouthItem:getVisual(), player:getVisual(), BloodBodyPartType.Head)
        data.mouthItem:getVisual():setBaseTexture(data.skintone)
        -- data.eyeItem:synchWithVisual()
        -- -- syncItemFields(player, data.mouthItem)
        -- data.mouthItem:syncItemFields()

        player:setWornItem(SPNAnimatedFaces.MouthOpen, data.mouthItem)
        -- sendClothing(player, data.mouthItem:getBodyLocation(), data.mouthItem)
    else
        -- Logger.Log("mouth close")
        player:removeWornItem(data.mouthItem)
        -- sendRemoveItemFromContainer(player:getInventory(), data.mouthItem)
    end

    ExpressionManager.SyncClothing(player)
end


---@param item ItemVisual
---@param body HumanVisual
---@param part BloodBodyPartType
function ExpressionManager.CopyBlood(item, body, part)
	item:setBlood(part, body:getBlood(part))
	item:setDirt(part, body:getDirt(part))
end


---@param player IsoPlayer
function ExpressionManager.CalculateBlinkLength(player)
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
function ExpressionManager.CalculateBlinkGap(player)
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
function ExpressionManager.GetOrCreateExpressionData(player)
    -- Logger.Log("GetOrCreateExpressionData " .. player:getUsername())

    local data = ExpressionManager.Players[player]
    if data then 
        if data.faceItem ~= player:getWornItem(SPNAnimatedFaces.Face) then
            ExpressionManager.CreateItems(player, data)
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
        playerWasSilentLastTick = true,
    }
    ExpressionManager.Players[player] = data

    ExpressionManager.CreateItems(player, data)
    return data
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.CreateItems(player, data)
    ExpressionManager.RemoveItems(player, data)
    local blinkName = player:isFemale() and "Base.F_Default_Blink" or "Base.M_Default_Blink" 
    local mouthName = player:isFemale() and "Base.F_Default_Mouth" or "Base.M_Default_Mouth" 
    data.skintone = player:getHumanVisual():getSkinTextureIndex()
    if SPNCC_ENABLED then
        ---@diagnostic disable-next-line: undefined-global
        data.faceItem = player:getWornItem(SPNCC.ItemBodyLocation.Face)
        if data.faceItem then 
            local name = data.faceItem:getFullType()
            blinkName = SPNCC_Data.EyeBlink[name]
            mouthName = SPNCC_Data.MouthOpen[name]
            data.skintone = data.faceItem:getVisual():getBaseTexture()
        end
    end
    if blinkName then
        Logger.Log("created blink item")
        data.eyeItem = ExpressionManager.CreateItem(player, blinkName, data.skintone)
    end
    if mouthName then
        Logger.Log("created mouth item")
        data.mouthItem = ExpressionManager.CreateItem(player, mouthName, data.skintone)
    end
end


---@param player IsoPlayer
function ExpressionManager.CreateItem(player, name, texture)
    if not name then return nil end
    local item = instanceItem(name)
    item:getVisual():setBaseTexture(texture)
    item:getVisual():setTextureChoice(texture)
    -- item:synchWithVisual()
    
	player:getInventory():AddItem(item)
	-- sendAddItemToContainer(player:getInventory(), item)

	-- player:setWornItem(item:getBodyLocation(), item)
    -- sendClothing(player, item:getBodyLocation(), item)
    return item
end


---@param player IsoPlayer
---@param item InventoryItem
function ExpressionManager.RemoveItem(player, item)
    if not item then return end
    player:removeWornItem(item)
    local inv = player:getInventory()
    inv:remove(item)
    -- sendRemoveItemFromContainer(inv, item)
end


---@param player IsoPlayer
function ExpressionManager.RemoveItems(player, data)
    ExpressionManager.RemoveItem(player, data.eyeItem)
    ExpressionManager.RemoveItem(player, data.mouthItem)
    data.eyeItem = nil
    data.mouthItem = nil
end


---@param player IsoPlayer
function ExpressionManager.SyncClothing(player)
	if isServer() then
        sendServerCommand("SPNAnimatedFaces", "OnClothingUpdated", {})
        return
    end
    player:resetModelNextFrame()
    -- triggerEvent("OnClothingUpdated", player)
end


-- function LocalExpressions.ApplyModOptions()
--     if LocalExpressions.EnableBlink and LocalExpressions.EnableMouth then return end
--     for player, data in pairs(LocalExpressions.Players) do
--         LocalExpressions.RemoveItems(player, data)
--     end
--     LocalExpressions.Players = {}
-- end


Events.OnWeaponSwing.Add(ExpressionManager.OnWeaponSwing)
Events.OnTick.Add(ExpressionManager.OnTick)


return ExpressionManager