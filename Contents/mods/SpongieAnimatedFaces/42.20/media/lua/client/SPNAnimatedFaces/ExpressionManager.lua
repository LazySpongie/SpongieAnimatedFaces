if isServer() then return end


local ExpressionManager = {}

local Logger = require("SPNAnimatedFaces/Logger")

local SPNCC_ENABLED = getActivatedMods():contains("SPNCC")
local SPNCC_Data
if SPNCC_ENABLED then
    ---@diagnostic disable-next-line: unresolved-require
    SPNCC_Data = require("CharacterCustomisation/SPNCC_Data")
end


ExpressionManager.EnableBlink = true
ExpressionManager.EnableMouth = true
ExpressionManager.EnableOtherPlayers = true
ExpressionManager.EnableConditionalSpeech = true
ExpressionManager.ViewpointDisableMoving = false

local mpPlayerUpdateRange = 50
local mpPlayerMaxRange = 500

local defaultBlinkLength = 0.5
local blinkLengthMax = 2.0
local blinkLengthMin = 0.1

local defaultBlinkGap = 5.0
local blinkGapMax = 10.0
local blinkGapMin = 2.0

local updatePlayerListDelay = 4000
local updatePlayersDelay = 5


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

local shoutText = {
    "HEY!",
    "OVER HERE!",
    "HEY YOU!",
    "hey",
    "psst",
    "pssst!",
}


---@class ExpressionData
---@field faceItem string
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
---@field remotePlayerSetWornItemsAfterLoad boolean


---@type table<IsoPlayer, ExpressionData>
ExpressionManager.Players = {}

---@type table<integer, IsoPlayer>
ExpressionManager.PlayersToRemove = {}

local timeSinceLastTick = 0.0
local updatePlayerListTimer = 0
local updatePlayersTimer = 0


---@param message ChatMessage
---@param id integer
function ExpressionManager.OnChatMessage(message, id)
    if not ExpressionManager.EnableMouth then return end

    -- Logger.Log("OnChatMessage")
    local author = message:getAuthor()
    id  = message:getChatID()
    local text = message:getText()
    
    local player = nil
    local data = nil

    if id == 4 or id == 5 then return end

    for _player, _data in pairs(ExpressionManager.Players) do
        if _player:getUsername() == author then
            player = _player
            data = _data
            break
        end
    end
    if not player then return end
    
    -- filter out shouts
    if id == 2 then
        for i, shout in ipairs(shoutText) do
            if string.match(text, shout) then
                return
            end
        end
    end

    local mouthFlaps = ExpressionManager.GetMouthFlapsFromText(text)
    ExpressionManager.DoPlayerSpeech(player, mouthFlaps)
end


---@param text string
function ExpressionManager.GetMouthFlapsFromText(text)
    local first = string.sub(text, 1, 1)
    if first == "*" then return 0 end

    text = text:gsub( "%W", "" )
    local length = string.len(text)
    local mouthFlaps = math.floor((length/3)+0.5)
    return mouthFlaps
end


function ExpressionManager.OnTick()
    if not ExpressionManager.EnableBlink and not ExpressionManager.EnableMouth then return end
    ExpressionManager.UpdatePlayerList()
    ExpressionManager.UpdatePlayers()
end


function ExpressionManager.UpdatePlayerList()
    updatePlayerListTimer = updatePlayerListTimer - 1 
    if updatePlayerListTimer > 0 then return end
    updatePlayerListTimer = updatePlayerListDelay

    Logger.Log("ExpressionManager.UpdatePlayerList")

    if isClient() then
        local players = getOnlinePlayers()
        local newPlayerData = {}
        for i = 0, players:size()-1, 1 do
            local player = players:get(i)
            local data = ExpressionManager.GetOrCreateExpressionData(player)
            if data then 
                newPlayerData[player] = data
            end
        end
        ExpressionManager.Players = newPlayerData
    else
        local player = getPlayer()
        ExpressionManager.GetOrCreateExpressionData(player)
    end
end


function ExpressionManager.UpdatePlayers()
    timeSinceLastTick = timeSinceLastTick + getGameTime():getTimeDelta()

    updatePlayersTimer = updatePlayersTimer - 1 
    if updatePlayersTimer > 0 then return end
    updatePlayersTimer = updatePlayersDelay

    if isClient() then
        for player, data in pairs(ExpressionManager.Players) do
            ExpressionManager.DoPlayer(player, data)
        end
    else
        local player = getPlayer()
        local data = ExpressionManager.Players[player]
        ExpressionManager.DoPlayer(player, data)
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
---@param data ExpressionData
function ExpressionManager.DoPlayer(player, data)
    if not player then 
        Logger.LogError("Player is null in DoPlayer")
        return
    end
    if not data then 
        Logger.LogError(player:getUsername() .. " does not have expression data in DoPlayer, something has gone wrong")
        return
    end

    if not player:isAlive() then 
        ExpressionManager.RemoveItems(player, data)
        return
    end

    if not player:isLocalPlayer() then
        if not data.remotePlayerSetWornItemsAfterLoad then
            data.remotePlayerSetWornItemsAfterLoad = player:getWornItems():size() == player:getItemVisuals():size()
        end
        if player:getDistanceSq(getPlayer()) > mpPlayerUpdateRange then 
            data.mouthFlaps = 0
            return
        end
    end

    if ExpressionManager.ViewpointDisableMoving and (player:isPlayerMoving() or player:isSeatedInVehicle()) then
        data.mouthFlaps = 0
        return
    end
    
    ExpressionManager.DoBlink(player, data)
    ExpressionManager.DoMouth(player, data)

    ExpressionManager.ReconstructVisualsMP(player, data)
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

    if mouthWasOpenLastTick ~= data.mouthOpen then
        ExpressionManager.UpdateMouthVisual(player, data)
    end
end


---@param player IsoPlayer
function ExpressionManager.IsPlayerMakingSound(player)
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
    ExpressionManager.DoPlayerAttackMouth(player, data, weapon)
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

    if ZombRand(21) >= roll then return end

    ExpressionManager.ForcePlayerMouth(player, time, true)
end


---@param player IsoPlayer
---@param mouthFlaps integer
function ExpressionManager.DoPlayerSpeech(player, mouthFlaps)
    local data = ExpressionManager.Players[player]
    if not data then return end

    data.mouthFlaps = 0

    if not player:isLocalPlayer() and player:getDistanceSq(getPlayer()) > mpPlayerUpdateRange then
        return
    end

    data.mouthFlaps = mouthFlaps
end


---@param player IsoPlayer
---@param time number
---@param open boolean
function ExpressionManager.ForcePlayerMouth(player, time, open)
    local data = ExpressionManager.Players[player]
    if not data then return end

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
        data.eyeTimer = ExpressionManager.CalculateBlinkLength(player)
    else
        data.eyeTimer = ExpressionManager.CalculateBlinkGap(player)
    end

    -- might not work
    if player:isDeathDragDown() then
        -- Logger.Log("isDeathDragDown")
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
---@param item InventoryItem
function ExpressionManager.AddVisual(player, item)
    ExpressionManager.CopyBlood(item:getVisual(), player:getVisual(), BloodBodyPartType.Head)
    player:getWornItems():setItem(item:getBodyLocation(), item)
end


---@param player IsoPlayer
---@param item InventoryItem
function ExpressionManager.RemoveVisual(player, item)
    player:getWornItems():remove(item)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.ReconstructVisualsMP(player, data)
    if player:isLocalPlayer() then return end

    local wornItems = player:getWornItems()
    local visuals = player:getItemVisuals()

    if wornItems:size() == visuals:size() then return end


    -- when loading into a server other players will only have item visuals and no worn items until your client receives a clothing sync packet
    -- without this players will appear naked locally until their clothing updates on the server
    if not data.remotePlayerSetWornItemsAfterLoad then
        for i = 0, visuals:size()-1, 1 do
            
            local visual = visuals:get(i)
            local item = instanceItem(visual:getItemType())
            if item then
                item:getVisual():copyVisualFrom(visual)
                wornItems:setItem(item:getBodyLocation(), item)
            end
        end
    end

    -- Logger.Log("rebuilding remote player item visuals")

    -- need to manually reconstruct the item visuals of remote players for some reason (vanilla clothing sync code does this as well)
    visuals:clear()
    for i = 0, wornItems:size()-1, 1 do
        local item = wornItems:get(i)
        visuals:add(item:getItem():getVisual())
    end

    ExpressionManager.SyncClothing(player)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.UpdateEyeVisual(player, data)
    if data.blink then
        ExpressionManager.AddVisual(player, data.eyeItem)
    else
        ExpressionManager.RemoveVisual(player, data.eyeItem)
    end

    ExpressionManager.SyncClothing(player)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.UpdateMouthVisual(player, data)
    if data.mouthOpen then
        ExpressionManager.AddVisual(player, data.mouthItem)
    else
        ExpressionManager.RemoveVisual(player, data.mouthItem)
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

    return length
end


---@param player IsoPlayer
function ExpressionManager.CalculateBlinkGap(player)
    local stats = player:getStats()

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

    return length
end


---@param player IsoPlayer
function ExpressionManager.GetOrCreateExpressionData(player)
    local isLocal = player:isLocalPlayer()
    if not isLocal and not ExpressionManager.EnableOtherPlayers then return nil end
    if not isLocal and player:getDistanceSq(getPlayer()) > mpPlayerMaxRange then return end

    if not player:isAlive() then return nil end

    local data = ExpressionManager.Players[player]
    if data and SPNCC_ENABLED then 
        -- check if face has been changed

        ---@diagnostic disable-next-line: undefined-global
        local face = player:getWornItem(SPNCC.ItemBodyLocation.Face)

        local hasRemovedOrAddedFace = (not data.faceItem) ~= (not face)
        local hasChangedFace = (face ~= nil) and (face:getFullType() ~= data.faceItem)
        local needsNewItems = hasChangedFace or hasRemovedOrAddedFace
        if needsNewItems then
            ExpressionManager.CreateItems(player, data)
        end

        return data 
    end

    data = {
        faceItem = nil,
        skintone = 0,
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
        remotePlayerSetWornItemsAfterLoad = false,
    }
    ExpressionManager.Players[player] = data

    ExpressionManager.CreateItems(player, data)
    return data
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.CreateItems(player, data)
    ExpressionManager.RemoveItems(player, data)

    local defaultBlinkName = player:isFemale() and "Base.F_Default_Blink" or "Base.M_Default_Blink" 
    local defaultMouthName = player:isFemale() and "Base.F_Default_Mouth" or "Base.M_Default_Mouth" 
    local blinkName = defaultBlinkName
    local mouthName = defaultMouthName

    data.skintone = player:getHumanVisual():getSkinTextureIndex()

    if SPNCC_ENABLED then
        data.faceItem = nil

        ---@diagnostic disable-next-line: undefined-global
        local item = player:getWornItem(SPNCC.ItemBodyLocation.Face)
        if item then
            data.faceItem = item:getFullType()
        end

        if data.faceItem then 
            blinkName = SPNCC_Data.EyeBlink[data.faceItem]
            mouthName = SPNCC_Data.MouthOpen[data.faceItem]
            data.skintone = item:getVisual():getBaseTexture()
        end
    end

    if not blinkName then
        blinkName = defaultBlinkName
    end
    if not mouthName then
        mouthName = defaultMouthName
    end

    if blinkName then
        data.eyeItem = ExpressionManager.CreateItem(player, blinkName, data.skintone)
    end
    if mouthName then
        data.mouthItem = ExpressionManager.CreateItem(player, mouthName, data.skintone)
    end
end


---@param player IsoPlayer
function ExpressionManager.CreateItem(player, name, texture)
    if not name then return nil end
    local item = instanceItem(name)
    if not item then
        Logger.LogError("item not found for name " .. name .. " for player " .. player:getUsername())
        return nil 
    end

    item:getVisual():setBaseTexture(texture)
    item:getVisual():setTextureChoice(texture)
    Logger.Log("created item " .. name .. " for player " .. player:getUsername())
    return item
end


---@param player IsoPlayer
---@param item InventoryItem
function ExpressionManager.RemoveItem(player, item)
    if not item then return end
    ExpressionManager.RemoveVisual(player, item)
end


---@param player IsoPlayer
---@param data ExpressionData
function ExpressionManager.RemoveItems(player, data)
    ExpressionManager.RemoveItem(player, data.eyeItem)
    ExpressionManager.RemoveItem(player, data.mouthItem)
    data.eyeItem = nil
    data.mouthItem = nil
end


---@param player IsoPlayer
function ExpressionManager.SyncClothing(player)
    triggerEvent("OnClothingUpdated", player)
    player:resetModelNextFrame()
end


function ExpressionManager.Reset()
    for player, data in pairs(ExpressionManager.Players) do
        ExpressionManager.RemoveItems(player, data)
    end
    ExpressionManager.Players = {}
    updatePlayerListTimer = 0
    updatePlayersTimer = 2
end


function ExpressionManager.ApplyModOptions()
    ExpressionManager.Reset()
end


Events.OnAddMessage.Add(ExpressionManager.OnChatMessage)
Events.OnWeaponSwing.Add(ExpressionManager.OnWeaponSwing)
Events.OnTick.Add(ExpressionManager.OnTick)


return ExpressionManager