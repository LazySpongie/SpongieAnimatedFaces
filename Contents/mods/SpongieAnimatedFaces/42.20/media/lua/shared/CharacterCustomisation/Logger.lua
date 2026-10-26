local Logger = {}

function Logger.Log(string)
	if not isDebugEnabled() then return end
	print("Spongie's Character Customisation : " .. tostring(string))
end


function Logger.LogError(string)
	print("Spongie's Character Customisation : ERROR : " .. tostring(string))
end

return Logger