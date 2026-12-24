-- ===========================================================================
--	Civilopedia - Resource Page Layout
-- ===========================================================================
local cityStateTypes = {}
for row in GameInfo.CSE_ClassTypes() do
	cityStateTypes[row.Type] = {
		row.TypeIcon,
		Locale.Lookup(row.TypeName)
	}
end

PageLayouts["Resource" ] = function(page)
	local sectionId = page.SectionId;
	local pageId = page.PageId;

	SetPageHeader(page.Title);
	SetPageSubHeader(page.Subtitle);

	local resource = GameInfo.Resources[pageId];
	if(resource == nil) then
		return;
	end
	local resourceType = resource.ResourceType;

	local resourceClasses = {
		RESOURCECLASS_BONUS = "LOC_RESOURCECLASS_BONUS_NAME",
		RESOURCECLASS_LUXURY = "LOC_RESOURCECLASS_LUXURY_NAME",
		RESOURCECLASS_STRATEGIC = "LOC_RESOURCECLASS_STRATEGIC_NAME",
		RESOURCECLASS_ARTIFACT = "LOC_RESOURCECLASS_ARTIFACT_NAME",
	}

	local resource_class = resourceClasses[resource.ResourceClassType];

	-- Get some info!
	local yield_changes = {};
	for row in GameInfo.Resource_YieldChanges() do
		if(row.ResourceType == resourceType) then
			local change = yield_changes[row.YieldType] or 0;
			yield_changes[row.YieldType] = change + row.YieldChange;
		end
	end

	for row in GameInfo.Yields() do
		local change = yield_changes[row.YieldType];
		if(change ~= nil) then
			table.insert(yield_changes, {change, row.IconString, Locale.Lookup(row.Name)}); 
		end
	end
	
	-- placement requirements
	local placement_requirements = {};
	for row in GameInfo.Resource_ValidFeatures() do
		if(row.ResourceType == resourceType) then
			local feature = GameInfo.Features[row.FeatureType];
			if(feature ~= nil) then
				table.insert(placement_requirements, {Locale.Lookup(feature.Name), feature.FeatureType});
			end
		end
	end
	
	for row in GameInfo.Resource_ValidTerrains() do
		if(row.ResourceType == resourceType) then
			local terrain = GameInfo.Terrains[row.TerrainType];
			if(terrain ~= nil) then
				table.insert(placement_requirements, {Locale.Lookup(terrain.Name), terrain.TerrainType});
			end
		end
	end
	table.sort(placement_requirements, function(a,b) return Locale.Compare(a[1],b[1]) == -1 end);

	local improvements = {};
	for row in GameInfo.Improvement_ValidResources() do
		if(row.ResourceType == resourceType) then
			local improvement = GameInfo.Improvements[row.ImprovementType];
			if(improvement) then
				table.insert(improvements, {{improvement.Icon, improvement.Name, improvement.ImprovementType}, improvement.Name});
			end
			
		end
	end

	local harvests = {};
	for row in GameInfo.Resource_Harvests() do
		if(row.ResourceType == resourceType) then
			table.insert(harvests, row);
		end
	end


	-- Woo boy.  Let me explain what's about  to happen.
	-- A few of the resources are created on the fly by great people as a modifier effect.
	-- We want to display these great people of greatness on the side-bar because we're great like that.
	-- To do this... 
	-- Catalogue all modifiers that contain our effect "EFFECT_GRANT_FREE_RESOURCE_IN_CITY" 
	-- Find out all instances of modifiers of those type that has our resource in question as the ResourceType argument.
	-- Find out what great people possess such modifiers
	-- PROFIT.
	local creators = {};
	local has_any_modifiers = false;
	local has_modifier = {};
	local is_resource_modifier = {};
	for row in GameInfo.DynamicModifiers() do
		if(row.EffectType== "EFFECT_GRANT_FREE_RESOURCE_IN_CITY") then
			is_resource_modifier[row.ModifierType] = true;
		end
	end

	for row in GameInfo.Modifiers() do
		if(is_resource_modifier[row.ModifierType]) then
			for args in GameInfo.ModifierArguments() do
				if(args.ModifierId == row.ModifierId) then
					if(args.Name == "ResourceType" and args.Value == resourceType) then
						has_any_modifiers = true;
						has_modifier[row.ModifierId] = true;
					end
				end
			end
		end
	end

	if(has_any_modifiers) then
		for row in GameInfo.GreatPersonIndividualActionModifiers() do
			if(has_modifier[row.ModifierId]) then
				local t = row.GreatPersonIndividualType
				local greatPerson = GameInfo.GreatPersonIndividuals[t];
				if(greatPerson) then
					
					local gpClass = GameInfo.GreatPersonClasses[greatPerson.GreatPersonClassType];
			
					if(gpClass and gpClass.UnitType) then
						local gpUnit = GameInfo.Units[gpClass.UnitType];
						if(gpUnit) then
							local name = greatPerson.Name;

							table.insert(creators, {{"ICON_" .. gpUnit.UnitType, name, t}, name});
						end	
					end
				end
			end
		end
	end

	-- Now to the right!
	AddPortrait("ICON_" .. resourceType);

	AddRightColumnStatBox("LOC_UI_PEDIA_TRAITS", function(s)
		s:AddSeparator();
	
		if(resource_class) then
			s:AddHeader(resource_class);
		end

		if(#yield_changes > 0) then
			for _, v in ipairs(yield_changes) do
				s:AddLabel(Locale.Lookup("LOC_TYPE_TRAIT_YIELD", v[1], v[2], v[3]));
			end
		end

		if(resource.Happiness > 0) then
			s:AddLabel(Locale.Lookup("LOC_TYPE_TRAIT_HAPPINESS", resource.Happiness));
		end

		s:AddSeparator();

	end);

	-- 资源分类
	local classificationList = ExposedMembers.DLHD.Utils.Resource_Classification_Map[resourceType] or {};
	local textList = {};
	for _, classificationType in ipairs(classificationList) do
		local classificationInfo = GameInfo.HD_ResourceClassificationTypes[classificationType];
		if classificationInfo and classificationInfo.Display then
			table.insert(textList, '[ICON_BULLET]' .. Locale.Lookup(classificationInfo.Name))
		end
	end

	if #textList > 0 then
		AddRightColumnStatBox("LOC_PEDIA_HD_RESOURCE_CLASSIFICATIONS_TEXT", function(s)
			s:AddSeparator();
			for _, text in ipairs(textList) do
				s:AddLabel(text);
			end
			s:AddSeparator();
		end)
	end
	
	AddRightColumnStatBox("LOC_UI_PEDIA_REQUIREMENTS", function(s)
		s:AddSeparator();

		local unlockedBy;
		if(resource.PrereqTech) then
			local tech = GameInfo.Technologies[resource.PrereqTech];
			if(tech) then
				unlockedBy = {
					Icon = "ICON_" .. tech.TechnologyType,
					Name = tech.Name,
					PediaKey = tech.TechnologyType
				};
			end
		end

		if(resource.PrereqCivic) then
			local civic = GameInfo.Civics[resource.PrereqCivic];
			if(civic) then
				unlockedBy = {
					Icon = "ICON_" .. civic.CivicType,
					Name = civic.Name,
					PediaKey = civic.CivicType
				};
			end
		end

		if(unlockedBy) then
			s:AddHeader("LOC_UI_PEDIA_UNLOCKED_BY");
			s:AddIconLabel({unlockedBy.Icon, unlockedBy.Name, unlockedBy.PediaKey}, unlockedBy.Name);
			s:AddSeparator();
		end

		-- HAX! OMG LAZY DEVELOPER HAX
		if(resourceType == "RESOURCE_CLOVES" or resourceType == "RESOURCE_CINNAMON") then
			local zanzibar = GameInfo.Civilizations["CIVILIZATION_ZANZIBAR"];
			if(zanzibar) then
				s:AddHeader("LOC_UI_PEDIA_SUZERAIN");

				s:AddIconLabel({"ICON_CIVILIZATION_ZANZIBAR", zanzibar.Name, zanzibar.CivilizationType}, zanzibar.Name);

				s:AddSeparator();
			end
		end

		if(#creators > 0) then
			s:AddHeader("LOC_UI_PEDIA_CREATED_BY");
			for i,v in ipairs(creators) do
				s:AddIconLabel(v[1], v[2]);
			end
			s:AddSeparator();
		end
		
		if(#placement_requirements > 0) then
			s:AddHeader("LOC_UI_PEDIA_PLACEMENT");

			for i, v in ipairs(placement_requirements) do
				local t = type(v);
				if(t == "table") then
					local tName = v[1];
					local tType = v[2];
					s:AddIconLabel({"ICON_" .. tType, tName, tType}, tName);

				elseif(t == "string") then
					s:AddLabel("[ICON_Bullet] " .. v);
				end
			end

			s:AddSeparator();
		end
	end);

	local isCivilizationResource = ExposedMembers.DLHD.Utils.IsResourceHasClassification(resourceType, 'RESOURCE_CLASSIFICATION_CIVILIZATION');
	local isCityStateResource = ExposedMembers.DLHD.Utils.IsResourceHasClassification(resourceType, 'RESOURCE_CLASSIFICATION_CITYSTATE');

	if isCivilizationResource then
		AddRightColumnStatBox("LOC_PEDIA_HD_CIVILIZATION_TEXT", function(s)
			s:AddSeparator();

			local civilizationResourceInfo = GameInfo.HD_Civilization_Resources[resourceType];
			if civilizationResourceInfo then
				local civilizationInfo = GameInfo.Civilizations[civilizationResourceInfo.CivilizationType];
				if civilizationInfo then
					s:AddIconLabel({'ICON_' .. civilizationInfo.CivilizationType, Locale.Lookup(civilizationInfo.Name)}, Locale.Lookup(civilizationInfo.Name));
				end
			end
		end);
	end

	if isCityStateResource then
		AddRightColumnStatBox("LOC_UI_PEDIA_CITY_STATE_TYPE", function(s)
			s:AddSeparator();

			local cityStateResourceInfo = GameInfo.HD_CityState_Resources[resourceType];
			if cityStateResourceInfo then
				local cityStateTypeInfo = cityStateTypes[cityStateResourceInfo.CityStateType];
				if cityStateTypeInfo then
					s:AddIconLabel({cityStateTypeInfo[1], cityStateTypeInfo[2]}, cityStateTypeInfo[2]);
				end
			end
		end);
	end

	AddRightColumnStatBox("LOC_PEDIA_HD_RESOURCE_IMPROVE_HARVEST_TEXT", function(s)
		s:AddSeparator();

		if(#improvements > 0) then
			s:AddHeader("LOC_UI_PEDIA_IMPROVED_BY");
			for i,v in ipairs(improvements) do
				s:AddIconLabel(v[1], v[2]);
			end
			s:AddSeparator();
		end
		
		if(#harvests > 0) then
			s:AddHeader("LOC_UI_PEDIA_HARVEST");
			for i,v in ipairs(harvests) do
				local yield = GameInfo.Yields[v.YieldType];
				if(yield) then
					s:AddLabel(Locale.Lookup("LOC_TYPE_TRAIT_YIELD", v.Amount, yield.IconString, yield.Name));
					if(v.PrereqTech) then
						local tech = GameInfo.Technologies[v.PrereqTech];
						if(tech) then
							s:AddIconLabel({"ICON_" .. tech.TechnologyType, tech.Name, tech.TechnologyType}, Locale.Lookup("LOC_UI_PEDIA_REQUIRES", tech.Name));
						end
					end
				end	
			end

			s:AddSeparator();	
		end
	end);

	-- Left Column!
  if GameInfo.HD_Monopoly_Resource_Categories then
		local industryStr = {};
		local corporationStr = {};

		for row in GameInfo.HD_Monopoly_Resource_Categories() do
			if row.ResourceType == resourceType then
				local categoryInfo = GameInfo.HD_Monopoly_Categories[row.Category];
				if categoryInfo then
					if categoryInfo.IndustryEffect then
						table.insert(industryStr, Locale.Lookup('LOC_RESOURCE_CLASSIFICATION_HD_' .. row.Category .. '_NAME') .. Locale.Lookup('LOC_TOOLTIP_HD_COLON_TEXT') .. "[NEWLINE]" .. Locale.Lookup("LOC_" .. categoryInfo.IndustryEffect .. "_DESCRIPTION"));
					end
					if categoryInfo.CorporationEffect then
						table.insert(corporationStr, Locale.Lookup('LOC_RESOURCE_CLASSIFICATION_HD_' .. row.Category .. '_NAME') .. Locale.Lookup('LOC_TOOLTIP_HD_COLON_TEXT') .. "[NEWLINE]" .. Locale.Lookup("LOC_" .. categoryInfo.CorporationEffect .. "_DESCRIPTION"));
					end
				end
			end
		end

		if #industryStr > 0 then
			local effectStr = '';
			for i, str in ipairs(industryStr) do
				if i > 1 then effectStr = effectStr .. "[NEWLINE][NEWLINE]"; end
				effectStr = effectStr .. str;
			end
			AddChapter("LOC_UI_PEDIA_RESOURCES_INDUSTRY_EFFECT_TEXT", effectStr);
		end

		if #corporationStr > 0 then
			local effectStr = '';
			for i, str in ipairs(corporationStr) do
				if i > 1 then effectStr = effectStr .. "[NEWLINE][NEWLINE]"; end
				effectStr = effectStr .. str;
			end
			AddChapter("LOC_UI_PEDIA_RESOURCES_CORPORATION_EFFECT_TEXT", effectStr);
		end

    -- 对应产品的名字、产出、特效
		local productList = {};
		local hasAnyProduct = false;
		for row in GameInfo.GreatWorks() do
			if row.GreatWorkObjectType == 'GREATWORKOBJECT_PRODUCT' and resourceType == 'RESOURCE_' .. string.sub(row.GreatWorkType, 19, string.len(row.GreatWorkType) - 2) then
				hasAnyProduct = true;
				productList[row.GreatWorkType] = {
					ProductStr = '[ICON_GREATWORK_PRODUCT] ' .. Locale.Lookup(row.Name) .. Locale.Lookup('LOC_TOOLTIP_HD_COLON_TEXT') .. '[NEWLINE]',
					TourismStr = '[ICON_BULLET]+' .. row.Tourism .. ' [ICON_TOURISM] ' .. Locale.Lookup('LOC_GREAT_WORKS_TOURISM')
				}
			end
		end

		for row in GameInfo.GreatWork_YieldChanges() do
			if productList[row.GreatWorkType] ~= nil then
				local yieldInfo = GameInfo.Yields[row.YieldType];
				productList[row.GreatWorkType].ProductStr = productList[row.GreatWorkType].ProductStr .. '[ICON_BULLET]+' .. row.YieldChange .. ' ' .. yieldInfo.IconString .. ' ' .. Locale.Lookup(yieldInfo.Name) .. '[NEWLINE]';
			end
		end

		for _, productInfo in pairs(productList) do
			productInfo.ProductStr = productInfo.ProductStr .. productInfo.TourismStr;
		end

		for row in GameInfo.HD_GreatWork_Text() do
			if productList[row.GreatWorkType] ~= nil then
				productList[row.GreatWorkType].ProductStr = productList[row.GreatWorkType].ProductStr .. '[NEWLINE][ICON_BULLET]' .. Locale.Lookup(row.Description);
			end
		end

		-- TEMPORARY CODE：
		-- 城邦资源 暂时不显示产品
		-- 等待2.3版本后再显示
		if hasAnyProduct and not (isCityStateResource) then
			local productStr = '';
			for _, productInfo in pairs(productList) do
				if productStr ~= '' then productStr = productStr .. "[NEWLINE][NEWLINE]"; end
				productStr = productStr .. productInfo.ProductStr;
			end
			AddChapter("LOC_UI_PEDIA_RESOURCES_PRODUCT_EFFECT_TEXT", productStr);
		end
  end


	local chapters = GetPageChapters(page.PageLayoutId);
	if(chapters) then
		for i, chapter in ipairs(chapters) do
			local chapterId = chapter.ChapterId;
			local chapter_header = GetChapterHeader(sectionId, pageId, chapterId);
			local chapter_body = GetChapterBody(sectionId, pageId, chapterId);

			AddChapter(chapter_header, chapter_body);
		end
	end
end
