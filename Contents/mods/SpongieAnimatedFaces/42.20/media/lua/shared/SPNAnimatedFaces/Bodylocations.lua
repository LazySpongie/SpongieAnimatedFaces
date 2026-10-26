if getActivatedMods():contains("SPNCC") then
	return
end

require("NPCs/BodyLocations")

local group = BodyLocations.getGroup("Human")
local locations = group:getAllLocations()

local function addLocation(name)
	group:getOrCreateLocation(name)
	group:moveLocationToIndex(name, 0)
end


addLocation(SPNAnimatedFaces.EyeBlink)
addLocation(SPNAnimatedFaces.MouthOpen)
