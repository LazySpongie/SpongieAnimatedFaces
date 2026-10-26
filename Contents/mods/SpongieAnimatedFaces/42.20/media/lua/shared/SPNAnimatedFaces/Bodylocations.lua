require("NPCs/BodyLocations")

local group = BodyLocations.getGroup("Human")
local locations = group:getAllLocations()

local index = 0
if getActivatedMods():contains("SPNCC") then
	index = locations:indexOf(SPNCC.ItemBodyLocation.BodyDetail)
end
local function addLocation(name)
	group:getOrCreateLocation(name)
	group:moveLocationToIndex(name, index)
end


addLocation(SPNAnimatedFaces.EyeBlink)
addLocation(SPNAnimatedFaces.MouthOpen)
