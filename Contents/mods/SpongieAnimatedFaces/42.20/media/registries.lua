---@diagnostic disable: undefined-global

SPNAnimatedFaces = {}

-- need to reuse the same bodylocations so that SPNCC addons dont need a compatibility patch

if SPNCC and SPNCC.ItemBodyLocation then
    print("SPNAnimatedFaces registries.lua : SPNCC bodylocations loaded first")
    
    SPNAnimatedFaces.EyeBlink = SPNCC.ItemBodyLocation.EyeBlink
    SPNAnimatedFaces.MouthOpen = SPNCC.ItemBodyLocation.MouthOpen
    return
end

SPNAnimatedFaces.EyeBlink = ItemBodyLocation.register("SPNCC:EyeBlink")
SPNAnimatedFaces.MouthOpen = ItemBodyLocation.register("SPNCC:MouthOpen")