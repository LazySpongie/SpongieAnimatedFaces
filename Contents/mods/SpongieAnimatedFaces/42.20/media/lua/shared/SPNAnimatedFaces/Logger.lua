local Logger = {}

function Logger.Log(string)
	if not isDebugEnabled() then return end
	print("Spongie's Animated Faces : " .. tostring(string))
end


function Logger.LogError(string)
	print("Spongie's Animated Faces : ERROR : " .. tostring(string))
end

return Logger