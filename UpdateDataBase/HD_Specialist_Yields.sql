-- ============================================================================
-- 专家额外产出/伟人
insert or ignore into HD_Binary_Compress_Keys (Key, MaxExp) select
	'HD_PLOT_BINARY_COMPRESS_SPECIALIST_YIELD_' || YieldType, 9
from Yields;

insert or ignore into HD_Binary_Compress_Keys (Key, MaxExp) select
	'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType, 9
from GreatPersonClasses where AvailableInTimeline = 1;

-- 产出
insert or ignore into BuildingModifiers (BuildingType, ModifierId)
	select 'BUILDING_HD_CITY_DUMMY', 'HD_CITY_SPECIALIST_YIELD_' || YieldType || '_' || Exp
from HD_Binary_Compress, Yields where Exp < 10;

insert or ignore into Modifiers (ModifierId, ModifierType, OwnerRequirementSetId)
	select 'HD_CITY_SPECIALIST_YIELD_' || YieldType || '_' || Exp, 'MODIFIER_SINGLE_CITY_ADJUST_YIELD_CHANGE', 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_YIELD_' || YieldType || '_' || Exp || '_REQUIREMENTS'
from HD_Binary_Compress, Yields where Exp < 10;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_CITY_SPECIALIST_YIELD_' || YieldType || '_' || Exp, 'Amount', Amount
from HD_Binary_Compress, Yields where Exp < 10;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_CITY_SPECIALIST_YIELD_' || YieldType || '_' || Exp, 'YieldType', YieldType
from HD_Binary_Compress, Yields where Exp < 10;

-- 伟人点
insert or ignore into BuildingModifiers (BuildingType, ModifierId)
	select 'BUILDING_HD_CITY_DUMMY', 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType || '_' || Exp
from HD_Binary_Compress, GreatPersonClasses where Exp < 10 and AvailableInTimeline = 1;

insert or ignore into Modifiers (ModifierId, ModifierType, OwnerRequirementSetId)
	select 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType || '_' || Exp, 'MODIFIER_PLAYER_DISTRICT_ADJUST_GREAT_PERSON_POINTS', 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType || '_' || Exp || '_REQUIREMENTS'
from HD_Binary_Compress, GreatPersonClasses where Exp < 10 and AvailableInTimeline = 1;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType || '_' || Exp, 'Amount', Amount
from HD_Binary_Compress, GreatPersonClasses where Exp < 10 and AvailableInTimeline = 1;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_GPP_' || GreatPersonClassType || '_' || Exp, 'GreatPersonClassType', GreatPersonClassType
from HD_Binary_Compress, GreatPersonClasses where Exp < 10 and AvailableInTimeline = 1;

-- 负金币
insert or ignore into HD_Binary_Compress_Keys (Key, MaxExp) values
	('HD_PLOT_BINARY_COMPRESS_SPECIALIST_YIELD_NEGA_YIELD_GOLD', 9);

insert or ignore into BuildingModifiers (BuildingType, ModifierId)
	select 'BUILDING_HD_CITY_DUMMY', 'HD_CITY_SPECIALIST_YIELD_NEGA_YIELD_GOLD_' || Exp
from HD_Binary_Compress where Exp < 10;

insert or ignore into Modifiers (ModifierId, ModifierType, OwnerRequirementSetId)
	select 'HD_CITY_SPECIALIST_YIELD_NEGA_YIELD_GOLD_' || Exp, 'MODIFIER_SINGLE_CITY_ADJUST_YIELD_CHANGE', 'HD_PLOT_BINARY_COMPRESS_SPECIALIST_YIELD_NEGA_YIELD_GOLD_' || Exp || '_REQUIREMENTS'
from HD_Binary_Compress where Exp < 10;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_CITY_SPECIALIST_YIELD_NEGA_YIELD_GOLD_' || Exp, 'Amount', -Amount
from HD_Binary_Compress where Exp < 10;

insert or ignore into ModifierArguments (ModifierId, Name, Value)
	select 'HD_CITY_SPECIALIST_YIELD_NEGA_YIELD_GOLD_' || Exp, 'YieldType', 'YIELD_GOLD'
from HD_Binary_Compress where Exp < 10;