-- ===========================================================================
-- Utils
-- ===========================================================================
ExposedMembers.DLHD = ExposedMembers.DLHD or {};
ExposedMembers.DLHD.Utils = ExposedMembers.DLHD.Utils or {};
Utils = ExposedMembers.DLHD.Utils;

-- 数据记录 用于UI界面展示
local CITY_SPECIALIST_YIELDS_RECORD_TAG = 'HD_CITY_SPECIALIST_YIELDS_RECORD';

-- ===========================================================================
-- Base Functions
-- ===========================================================================
function SpecialistYieldsButtonReset()
  -- 获取城市对象，玩家当前UI选中的城市
  local city = UI.GetHeadSelectedCity();
  -- 判断是否显示按钮
  if city then
    local playerId = city:GetOwner();
    local player = Players[playerId];
    if player then
      local toolTipStr = "";
      local textList = {};

      local data = city:GetProperty(CITY_SPECIALIST_YIELDS_RECORD_TAG) or {};
      -- if #data == 0 then
      --   print(Locale.Lookup(city:GetName()) .. "没有任何专家区域");
      -- end

      -- 排序
      table.sort(data, function(a, b)
        local sortIndex_a = Utils.DistrictSortMap[a.DistrictType] or 10000;
        local sortIndex_b = Utils.DistrictSortMap[b.DistrictType] or 10000;
        if sortIndex_a == sortIndex_b then
          return a.DistrictIndex < b.DistrictIndex;
        end
        return sortIndex_a < sortIndex_b;
      end)

      -- 数据列表
      local totalData = {
        Yields = {},
        GPPs = {}
      };
      local districtList = {};    

      -- 遍历区域数据
      for _, DistrictData in ipairs(data) do
        -- DistrictType
        -- DistrictIndex
        -- YieldMap
          -- K: YieldType
          -- V: 
            -- BaseAmount
            -- ExtraAmount
            -- ScalingFactor
        -- GPPMap
          -- K: GreatPersonClassType
          -- V:
            -- BaseAmount
            -- ExtraAmount
            -- ScalingFactor
        -- WorkerAmount
        local districtInfo = GameInfo.Districts[DistrictData.DistrictType];
        if districtInfo then
          local districtText = '[NEWLINE]' .. Locale.Lookup(
            'LOC_TOOLTIP_CITY_DISTRICT_SPECIALIST_YIELDS',
            '[ICON_' .. DistrictData.DistrictType .. ']',
            districtInfo.Name,
            DistrictData.WorkerAmount
          );

          for _, YieldInfo in ipairs(Utils.YieldSortedList) do
            local YieldData = DistrictData.YieldMap[YieldInfo[1]];
            if YieldData then
              local amount = totalData.Yields[YieldInfo[1]] or 0;
              local amountPerSpecialist = (YieldData.BaseAmount + YieldData.ExtraAmount) * YieldData.ScalingFactor;
              amount = amount + amountPerSpecialist * DistrictData.WorkerAmount;
              totalData.Yields[YieldInfo[1]] = amount;
              if amountPerSpecialist > 0 then
                districtText = districtText .. '[NEWLINE]' .. '+' .. amountPerSpecialist .. ' ' .. YieldInfo[3] .. ' ' .. Locale.Lookup(YieldInfo[2]) .. ' / [ICON_CITIZEN]';
              elseif amountPerSpecialist < 0 then
                districtText = districtText .. '[NEWLINE]' .. amountPerSpecialist .. ' ' .. YieldInfo[3] .. ' ' .. Locale.Lookup(YieldInfo[2]) .. ' / [ICON_CITIZEN]';
              end
            end
          end
          for _, GreatPersonClassInfo in ipairs(Utils.GreatPersonSortedList) do
            local GPPData = DistrictData.GPPMap[GreatPersonClassInfo[1]];
            if GPPData then
              local amount = totalData.GPPs[GreatPersonClassInfo[1]] or 0;
              local amountPerSpecialist = (GPPData.BaseAmount + GPPData.ExtraAmount) * GPPData.ScalingFactor;
              amount = amount + amountPerSpecialist * DistrictData.WorkerAmount;
              totalData.GPPs[GreatPersonClassInfo[1]] = amount;
              if amountPerSpecialist > 0 then
                districtText = districtText .. '[NEWLINE]' .. '+' .. amountPerSpecialist .. ' ' .. GreatPersonClassInfo[3] .. ' ' .. Locale.Lookup(GreatPersonClassInfo[2]) .. ' / [ICON_CITIZEN]';
              end
            end
          end

          table.insert(districtList, districtText);
        end
      end

      -- 城市总数据
      local cityTextNum = 0;
      table.insert(textList, Locale.Lookup('LOC_TOOLTIP_CITY_SPECIALIST_YIELDS'));

      for row in GameInfo.Yields() do
        local amount = totalData.Yields[row.YieldType] or 0;
        if amount > 0 then
          cityTextNum = cityTextNum + 1;
          table.insert(textList, '+' .. math.ceil(amount) .. ' ' .. row.IconString .. ' ' .. Locale.Lookup(row.Name));
        elseif amount < 0 then
          cityTextNum = cityTextNum + 1;
          table.insert(textList, math.ceil(amount) .. ' ' .. row.IconString .. ' ' .. Locale.Lookup(row.Name));
        end
      end

      for row in GameInfo.GreatPersonClasses() do
        local amount = totalData.GPPs[row.GreatPersonClassType] or 0;
        if amount > 0 then
          cityTextNum = cityTextNum + 1;
          table.insert(textList, '+' .. math.ceil(amount) .. ' ' .. row.IconString .. ' ' .. Locale.Lookup(row.Name));
        end
      end

      if cityTextNum == 0 then
        textList[1] = Locale.Lookup('LOC_TOOLTIP_CITY_SPECIALIST_YIELDS_NONE');
      end

      -- 区域详细数据
      for _, text in ipairs(districtList) do
        table.insert(textList, text);
      end

      -- 拼接文本
      if #textList > 0 then
        for i, str in ipairs(textList) do
          if i > 1 then toolTipStr = toolTipStr .. '[NEWLINE]'; end
          toolTipStr = toolTipStr .. str;
        end
        toolTipStr = toolTipStr .. '[NEWLINE][NEWLINE]' .. Locale.Lookup('LOC_TOOLTIP_REFRESH_DATA_TEXT');
        Controls.SpecialistYields_Button_Stack:SetHide(false);
        Controls.SpecialistYields_Button:SetToolTipString(toolTipStr);
      else
        Controls.SpecialistYields_Button_Stack:SetHide(true);
      end
    else
      Controls.SpecialistYields_Button_Stack:SetHide(true);
    end
  else
    Controls.SpecialistYields_Button_Stack:SetHide(true);
  end
end

-- ===========================================================================
-- Events Functions
-- ===========================================================================
--添加按钮到城市面板
function AddSpecialistYieldsButton()
  local context = ContextPtr:LookUpControl("/InGame/CityPanel/ActionStack")
  if context then
      Controls.SpecialistYields_Button_Stack:ChangeParent(context)
      Controls.SpecialistYields_Button:RegisterCallback(Mouse.eLClick, function()
        RefreshSpecialistYieldsProperty();
      end)
      Controls.SpecialistYields_Button:RegisterCallback(Mouse.eMouseEnter, function()
        UI.PlaySound("Main_Menu_Mouse_Over")
      end)
      -- 刷新按钮
      SpecialistYieldsButtonReset()
  end
end

-- 城市选中时
function SpecialistYieldsCitySelectChange(ownerId, cityId, i, j, k, isSelected)
  -- 获得本地玩家
  local loaclPlayerId = Game.GetLocalPlayer()
  -- 本地玩家是否与触发该事件的玩家一致，是否选中城市
  if ownerId == loaclPlayerId and isSelected then
      -- 是，且选中城市
      -- 刷新按钮
      SpecialistYieldsButtonReset()
  end
  -- 这个函数似乎有点多余
end

-- 按钮点击事件
function RefreshSpecialistYieldsProperty()
  -- 获取玩家当前UI选中的城市对象
  local city = UI.GetHeadSelectedCity()
  if city then
    local playerId = city:GetOwner();
    if playerId == Game.GetLocalPlayer() then
      UI.RequestPlayerOperation(
        Game.GetLocalPlayer(),
        PlayerOperations.EXECUTE_SCRIPT,
        {
          CityId = city:GetID(),
          OnStart = 'HD_RefreshSpecialistYieldsProperty'
        }
      );
    end
  end
end

-- ===========================================================================
-- Initialize
-- ===========================================================================
function Initialize()
  -------------------Events-------------------
  Events.LoadGameViewStateDone.Add(AddSpecialistYieldsButton)
  Events.CitySelectionChanged.Add(SpecialistYieldsCitySelectChange)
  -------------------Resets-------------------
  -- 本地玩家换了后刷新一遍
  Events.LocalPlayerChanged.Add(SpecialistYieldsButtonReset)

  -- 刷新按钮的时机
  Events.CityAddedToMap.Add(SpecialistYieldsButtonReset)
  Events.CityProductionQueueChanged.Add(SpecialistYieldsButtonReset)
  Events.CityProductionUpdated.Add(SpecialistYieldsButtonReset)
  Events.CityProductionChanged.Add(SpecialistYieldsButtonReset)
  Events.CityProductionCompleted.Add(SpecialistYieldsButtonReset)
  Events.CityPopulationChanged.Add(SpecialistYieldsButtonReset)
  Events.TurnEnd.Add(SpecialistYieldsButtonReset)

  --------------------------------------------
  print('Initial success!')
end

Initialize()