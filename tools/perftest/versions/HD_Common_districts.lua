Utils.GetDistrictIndex = function(districtType)
	local row = GameInfo.Districts[districtType]
	if row then
		return row.Index
	end
	return nil
end

Utils.IsDistrictType = function(districtType, targetType, noUniqueReplace)
	-- print(districtType, targetType, noUniqueReplace)
	local index = Utils.GetDistrictIndex(targetType)
	if index then
		if districtType == index then
			return true
		end
		if noUniqueReplace then
			return false
		end
		for tRow in GameInfo.DistrictReplaces() do
			if tRow.ReplacesDistrictType == targetType then
				if districtType == Utils.GetDistrictIndex(tRow.CivUniqueDistrictType) then
					return true
				end
			end
		end
	end
	return false
end
