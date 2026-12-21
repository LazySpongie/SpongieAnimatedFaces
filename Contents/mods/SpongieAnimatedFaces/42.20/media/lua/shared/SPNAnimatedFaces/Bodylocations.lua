if getActivatedMods():contains("SPNCC") then
	local group = BodyLocations.getGroup("Human")
	local idx = group:indexOf(ItemBodyLocation.MAKE_UP_LIPS) + 1
	group:moveLocationToIndex(SPNAnimatedFaces.MouthOpen, idx)
	return
end


local group = BodyLocations.getGroup("Human")


group:getOrCreateLocation(SPNAnimatedFaces.EyeBlink)
group:moveLocationToIndex(SPNAnimatedFaces.EyeBlink, 0)

group:getOrCreateLocation(SPNAnimatedFaces.MouthOpen)
local idx = group:indexOf(ItemBodyLocation.MAKE_UP_LIPS) + 1
group:moveLocationToIndex(SPNAnimatedFaces.MouthOpen, idx)