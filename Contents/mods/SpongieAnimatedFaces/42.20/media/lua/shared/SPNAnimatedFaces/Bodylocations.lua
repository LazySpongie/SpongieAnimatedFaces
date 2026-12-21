if getActivatedMods():contains("SPNCC") then
	return
end

require("NPCs/BodyLocations")

local group = BodyLocations.getGroup("Human")
local locations = group:getAllLocations()


group:getOrCreateLocation(SPNAnimatedFaces.EyeBlink)
group:moveLocationToIndex(SPNAnimatedFaces.EyeBlink, 0)

group:getOrCreateLocation(SPNAnimatedFaces.MouthOpen)
local idx = group:indexOf(ItemBodyLocation.MAKE_UP_LIPS) + 1
group:moveLocationToIndex(SPNAnimatedFaces.MouthOpen, idx)