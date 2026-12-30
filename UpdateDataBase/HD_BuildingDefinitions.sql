-- 虚拟建筑记录表
create table if not exists HD_DUMMY_BUILDINGS (
	BuildingType TEXT not null,
	HasGreatWorkSlot Boolean Default 0,
	primary key (BuildingType)
);

insert or ignore into Types (Type, Kind) values
	-- 首都初始城墙
	('BUILDING_WALLS_EARLY',																					'KIND_BUILDING'),
	-- 新市中心建筑
	('BUILDING_NILOMETER_HD',																					'KIND_BUILDING'),
	('BUILDING_HD_YUNSHAO_MANSION',																		'KIND_BUILDING'),
	('BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY',											'KIND_BUILDING'),
	('BUILDING_HD_TABLES_OF_LAW',																			'KIND_BUILDING'),
	-- 新圣地建筑
	('BUILDING_HD_ALCHEMY_ROOM',	        														'KIND_BUILDING'),
	-- 新学院建筑
	('BUILDING_HD_DATA_CENTER',																				'KIND_BUILDING'),
	-- 新商业中心建筑
	('BUILDING_FAIR',																									'KIND_BUILDING'),
	-- 新工业区建筑
	('BUILDING_HD_ELECTRONICS_FACTORY',																'KIND_BUILDING'),
	('BUILDING_HD_INTERNET_COMPANY',																	'KIND_BUILDING'),
	-- 新娱乐中心建筑
	('BUILDING_HD_SALON',																							'KIND_BUILDING'),
	-- 新社区建筑
	('BUILDING_HD_VILLA',	        																		'KIND_BUILDING'),
	('BUILDING_HD_POLICE_STATION',																		'KIND_BUILDING'),
	('BUILDING_HD_MANSION',																						'KIND_BUILDING'),
	('BUILDING_HD_BUS_STOP',																					'KIND_BUILDING'),
	-- 新政府区/外交区建筑
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',		          							'KIND_BUILDING'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',		            							'KIND_BUILDING'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',	      							'KIND_BUILDING'),
	-- 虚拟建筑
	('BUILDING_HD_CITY_DUMMY',																				'KIND_BUILDING'),

	-- 巴西虚拟建筑
	('BUILDING_HD_STREET_CARNIVAL_INTERNAL',													'KIND_BUILDING'),
	('BUILDING_HD_WATER_STREET_CARNIVAL_INTERNAL',										'KIND_BUILDING'),
	-- 西班牙特色建筑
	('BUILDING_EL_ESCORIAL_PALACE',																		'KIND_BUILDING'),
	('TRAIT_LEADER_BUILDING_EL_ESCORIAL_PALACE',											'KIND_TRAIT'),
	-- 美国特色建筑
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',	      							'KIND_BUILDING'),
	('TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',	'KIND_TRAIT'),
	-- 格鲁吉亚虚拟/特色建筑
	('BUILDING_HD_MARANI_CELLAR',	      															'KIND_BUILDING'),
	('TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR',									'KIND_TRAIT'),
	('BUILDING_TRAIT_CIVILIZATION_GOLDEN_AGE_QUESTS',	      					'KIND_BUILDING'),
	('BUILDING_TRAIT_LEADER_RELIGION_CITY_STATES',	      						'KIND_BUILDING');

insert or ignore into Buildings (BuildingType, Name, Description, TraitType, PrereqTech, PrereqCivic, PrereqDistrict,
	Cost, Housing, Entertainment, Maintenance, CitizenSlots, RegionalRange, InternalOnly, OuterDefenseHitPoints, PurchaseYield, AdvisorType, GovernmentTierRequirement)
values
	('BUILDING_HD_SALON', 'LOC_BUILDING_HD_SALON_NAME', 'LOC_BUILDING_HD_SALON_DESCRIPTION', NULL, NULL, 'CIVIC_HUMANISM', 'DISTRICT_ENTERTAINMENT_COMPLEX',
		300, 0, 2, 4, 0, 6, 0, NULL, 'YIELD_GOLD', 'ADVISOR_GENERIC', NULL);

insert or ignore into BuildingPrereqs (Building, PrereqBuilding) values
	('BUILDING_HD_SALON', 'BUILDING_ARENA'),
	('BUILDING_STADIUM', 	'BUILDING_HD_SALON');

insert or ignore into MutuallyExclusiveBuildings (Building, MutuallyExclusiveBuilding) values
	('BUILDING_HD_SALON',	'BUILDING_ZOO'),
	('BUILDING_ZOO',			'BUILDING_HD_SALON');

update BuildingReplaces set ReplacesBuildingType = 'BUILDING_HD_SALON' where CivUniqueBuildingType = 'BUILDING_THERMAL_BATH';

insert or ignore into Building_GreatWorks (BuildingType, GreatWorkSlotType, NumSlots) values
	('BUILDING_HD_SALON', 		'GREATWORKSLOT_PALACE', 2),
	('BUILDING_THERMAL_BATH', 'GREATWORKSLOT_PALACE', 2);

-- ==============================================================================================================================================
-- 虚拟建筑
-- ==============================================================================================================================================
insert or ignore into Buildings (BuildingType, Name, Cost, Maintenance, AdvisorType, MustPurchase, InternalOnly) values
  ('BUILDING_HD_CITY_DUMMY',  											 'LOC_BUILDING_HD_CITY_DUMMY_NAME',  								0, 0, 'ADVISOR_GENERIC', 1, 1),
  ('BUILDING_TRAIT_CIVILIZATION_GOLDEN_AGE_QUESTS',  'LOC_TRAIT_CIVILIZATION_GOLDEN_AGE_QUESTS_NAME',  	0, 0, 'ADVISOR_GENERIC', 1, 1),
  ('BUILDING_TRAIT_LEADER_RELIGION_CITY_STATES',     'LOC_TRAIT_LEADER_RELIGION_CITY_STATES_NAME',  		0, 0, 'ADVISOR_GENERIC', 1, 1);

insert or ignore into Buildings_XP2 (BuildingType, Pillage) values
  ('BUILDING_HD_CITY_DUMMY',   												0),
  ('BUILDING_TRAIT_CIVILIZATION_GOLDEN_AGE_QUESTS',   0),
  ('BUILDING_TRAIT_LEADER_RELIGION_CITY_STATES',     	0);

insert or ignore into HD_DUMMY_BUILDINGS (BuildingType) values
  ('BUILDING_HD_CITY_DUMMY'),
  ('BUILDING_TRAIT_CIVILIZATION_GOLDEN_AGE_QUESTS'),
  ('BUILDING_TRAIT_LEADER_RELIGION_CITY_STATES');

insert or ignore into HD_Trait_Unique_Dummy_Buildings (TraitType, BuildingType) values
  ('TRAIT_LEADER_RELIGION_CITY_STATES',    	'BUILDING_TRAIT_LEADER_RELIGION_CITY_STATES');

-- ==============================================================================================================================================
insert or replace into Buildings (BuildingType, Name, Cost, Description, InternalOnly, OuterDefenseHitPoints) values
	('BUILDING_WALLS_EARLY', 			'LOC_BUILDING_WALLS_EARLY_NAME', 		1, 		'LOC_BUILDING_WALLS_EARLY_DESCRIPTION',		1,				25);

insert or replace into Buildings (BuildingType, Name, Cost, Description, PrereqTech, PrereqCivic, PrereqDistrict, PurchaseYield, Housing) values
	-- 测量仪
	('BUILDING_NILOMETER_HD', 'LOC_BUILDING_NILOMETER_HD_NAME', 60, 'LOC_BUILDING_NILOMETER_HD_DESCRIPTION', 'TECH_IRRIGATION', null, 'DISTRICT_CITY_CENTER', 'YIELD_GOLD', null),
	-- 王廷
	('BUILDING_HD_TABLES_OF_LAW', 'LOC_BUILDING_HD_TABLES_OF_LAW_NAME', 50, 'LOC_BUILDING_HD_TABLES_OF_LAW_DESCRIPTION', null, 'CIVIC_CODE_OF_LAWS', 'DISTRICT_CITY_CENTER', 'YIELD_GOLD', null),
	-- 云韶府
	('BUILDING_HD_YUNSHAO_MANSION', 'LOC_BUILDING_HD_YUNSHAO_MANSION_NAME', 0, 'LOC_BUILDING_HD_YUNSHAO_MANSION_DESCRIPTION', NULL, NULL, 'DISTRICT_CITY_CENTER',	NULL, 0),
	('BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY', 'LOC_BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY_NAME', 0, NULL, NULL, NULL, NULL, NULL, 0),
	-- 玛拉尼酒窖
	('BUILDING_HD_MARANI_CELLAR', 'LOC_BUILDING_HD_MARANI_CELLAR_NAME', 60, 'LOC_BUILDING_HD_MARANI_CELLAR_DESCRIPTION', 'TECH_POTTERY', NULL, 'DISTRICT_CITY_CENTER',	'YIELD_GOLD', 1);

insert or ignore into Buildings (BuildingType, Name, PrereqDistrict, Cost, Maintenance, AdvisorType, MustPurchase, InternalOnly) values
	-- 巴西UD虚拟建筑
	('BUILDING_HD_STREET_CARNIVAL_INTERNAL', 'LOC_DISTRICT_STREET_CARNIVAL_NAME', 'DISTRICT_STREET_CARNIVAL', 0, 0, 'ADVISOR_GENERIC', 1, 1),
	('BUILDING_HD_WATER_STREET_CARNIVAL_INTERNAL', 'LOC_DISTRICT_WATER_STREET_CARNIVAL_NAME', 'DISTRICT_WATER_STREET_CARNIVAL', 0, 0, 'ADVISOR_GENERIC', 1, 1);

insert or replace into Buildings
	(BuildingType, Name, Cost, Description, PrereqTech, PrereqCivic, PrereqDistrict, PurchaseYield, CitizenSlots) 
values
	-- 集市
	('BUILDING_FAIR', 'LOC_BUILDING_FAIR_NAME', 65, null, null, 'CIVIC_FOREIGN_TRADE', 'DISTRICT_COMMERCIAL_HUB', 'YIELD_GOLD', 1);

update Buildings set Maintenance = 1 where BuildingType in (
	'BUILDING_NILOMETER_HD',
	'BUILDING_HD_MARANI_CELLAR'
);
update Buildings set MaxPlayerInstances = 1, MustPurchase = 1 where BuildingType = 'BUILDING_HD_YUNSHAO_MANSION';
update Buildings set InternalOnly = 1 where BuildingType = 'BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY';
update Buildings set MaxPlayerInstances = 1 where BuildingType = 'BUILDING_HD_TABLES_OF_LAW';

insert or ignore into BuildingPrereqs
	(Building,												PrereqBuilding)
values
	('BUILDING_HD_TABLES_OF_LAW',			'BUILDING_PALACE'),
	('BUILDING_HD_YUNSHAO_MANSION',		'BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY'),
	('BUILDING_MARKET',								'BUILDING_FAIR');

insert or ignore into BuildingPrereqs (Building, PrereqBuilding) select
	Building, 'BUILDING_FAIR'
from MutuallyExclusiveBuildings where MutuallyExclusiveBuilding = 'BUILDING_MARKET';

insert or ignore into BuildingPrereqs (Building, PrereqBuilding) select
	CivUniqueBuildingType, 'BUILDING_FAIR'
from BuildingReplaces where ReplacesBuildingType = 'BUILDING_MARKET';

insert or replace into Building_GreatPersonPoints
	(BuildingType,									GreatPersonClassType,							PointsPerTurn)
values
	('BUILDING_HD_YUNSHAO_MANSION',	'GREAT_PERSON_CLASS_MUSICIAN',		1),
	('BUILDING_FAIR',								'GREAT_PERSON_CLASS_MERCHANT',		1);

insert or replace into Building_GreatWorks
	(BuildingType, 									GreatWorkSlotType, 			NumSlots, ThemingSameObjectType, ThemingYieldMultiplier, ThemingTourismMultiplier, ThemingBonusDescription)
values
	('BUILDING_HD_YUNSHAO_MANSION', 'GREATWORKSLOT_MUSIC', 	6,				1,										 100,										 100,											'LOC_BUILDING_THEMINGBONUS_HD_YUNSHAO_MANSION');

insert or replace into Buildings_XP2 (BuildingType, Pillage) values
	('BUILDING_HD_TABLES_OF_LAW',	0),
	('BUILDING_HD_YUNSHAO_MANSION',	0),
	('BUILDING_HD_STREET_CARNIVAL_INTERNAL',	0),
	('BUILDING_HD_WATER_STREET_CARNIVAL_INTERNAL',	0);

insert or replace into HD_DUMMY_BUILDINGS (BuildingType) values
	('BUILDING_HD_YUNSHAO_MANSION'),
	('BUILDING_HD_YUNSHAO_MANSION_INTERNAL_ONLY'),
	('BUILDING_HD_STREET_CARNIVAL_INTERNAL'),
	('BUILDING_HD_WATER_STREET_CARNIVAL_INTERNAL');

insert or ignore into Buildings
	(BuildingType,														PrereqDistrict,										PrereqCivic,															Cost,	Maintenance,	CitizenSlots,	Housing,		PurchaseYield,		AdvisorType,					Name,																						Description)
values
	('BUILDING_HD_VILLA',											'DISTRICT_NEIGHBORHOOD',					'CIVIC_HOUSEHOLD_REGISTRATION_HD',				140,	1,						1,						1,					'YIELD_GOLD',			'ADVISOR_RELIGIOUS',	'LOC_BUILDING_HD_VILLA_NAME',				'LOC_BUILDING_HD_VILLA_DESCRIPTION'),
	('BUILDING_HD_POLICE_STATION',						'DISTRICT_CITY_CENTER',						'CIVIC_POLICE_SYSTEM_HD',									220,	4,						0,						1,					'YIELD_GOLD',			'ADVISOR_GENERIC',		'LOC_BUILDING_HD_POLICE_STATION_NAME',					'LOC_BUILDING_HD_POLICE_STATION_DESCRIPTION'),
	('BUILDING_HD_MANSION',										'DISTRICT_NEIGHBORHOOD',					'CIVIC_COMMERCIAL_CAPITALISM_HD',					400,	7,						2,						2,					null,							'ADVISOR_GENERIC',		'LOC_BUILDING_HD_MANSION_NAME',									'LOC_BUILDING_HD_MANSION_DESCRIPTION'),
	('BUILDING_HD_BUS_STOP',									'DISTRICT_NEIGHBORHOOD',					'CIVIC_SOCIAL_SCIENCE_HD',								220,	4,						1,						0,					'YIELD_GOLD',			'ADVISOR_GENERIC',		'LOC_BUILDING_HD_BUS_STOP_NAME',								'LOC_BUILDING_HD_BUS_STOP_DESCRIPTION');
update Buildings set MaxPlayerInstances = 1 where BuildingType = 'BUILDING_HD_MANSION';

insert or ignore into BuildingPrereqs
	(Building,															PrereqBuilding)
values
	('BUILDING_HD_MANSION',									'BUILDING_PALACE'),
	('BUILDING_HD_BUS_STOP',								'BUILDING_HD_VILLA'),
	('BUILDING_HD_BUS_STOP',								'BUILDING_HD_MANSION'),
	('BUILDING_FOOD_MARKET',								'BUILDING_HD_BUS_STOP'),
	('BUILDING_SHOPPING_MALL',							'BUILDING_HD_BUS_STOP');

insert or replace into Building_GreatWorks
	(BuildingType,													GreatWorkSlotType,						NumSlots)
values
	('BUILDING_HD_VILLA',										'GREATWORKSLOT_PALACE',				2),
	('BUILDING_HD_MANSION',									'GREATWORKSLOT_PALACE',				3);

insert or ignore into Buildings
	(BuildingType,														PrereqDistrict,			PrereqTech,											PrereqCivic,				  Cost,	Maintenance,	CitizenSlots,	PurchaseYield,		AdvisorType,						Name,																						Description)
values
	('BUILDING_HD_DATA_CENTER',								'DISTRICT_CAMPUS',	'TECH_BIG_DATA_HD',							null,									1200,	10,						4,						'YIELD_GOLD',			'ADVISOR_TECHNOLOGY',		'LOC_BUILDING_HD_DATA_CENTER_NAME',							'LOC_BUILDING_HD_DATA_CENTER_DESCRIPTION');
update Buildings set MaxPlayerInstances = 1 where BuildingType = 'BUILDING_HD_DATA_CENTER';

insert or ignore into BuildingPrereqs
	(Building,																PrereqBuilding)
values
	('BUILDING_HD_DATA_CENTER',								'BUILDING_RESEARCH_LAB');

insert or replace into Building_GreatPersonPoints
	(BuildingType,														GreatPersonClassType,							PointsPerTurn)
values
	('BUILDING_HD_DATA_CENTER',								'GREAT_PERSON_CLASS_SCIENTIST',		1);

insert or ignore into Buildings_XP2
	(BuildingType,                  					RequiredPower)
values
	('BUILDING_HD_DATA_CENTER',								10);

insert or ignore into Buildings
	(BuildingType,								PrereqDistrict,				PrereqTech,				  	Cost,	Maintenance,	CitizenSlots,	PurchaseYield,		AdvisorType,					Name,																	Description)
values
	('BUILDING_HD_ALCHEMY_ROOM',	'DISTRICT_HOLY_SITE',	'TECH_ALCHEMY_HD',		140,	2,						1,						'YIELD_GOLD',			'ADVISOR_RELIGIOUS',	'LOC_BUILDING_HD_ALCHEMY_ROOM_NAME',	'LOC_BUILDING_HD_ALCHEMY_ROOM_DESCRIPTION');

insert or ignore into MutuallyExclusiveBuildings
	(Building,										MutuallyExclusiveBuilding)
values
	('BUILDING_HD_ALCHEMY_ROOM',	'BUILDING_TEMPLE'),
	('BUILDING_TEMPLE',						'BUILDING_HD_ALCHEMY_ROOM');

insert or ignore into MutuallyExclusiveBuildings
	(Building,										MutuallyExclusiveBuilding)
select
	'BUILDING_HD_ALCHEMY_ROOM',		'BUILDING_STAVE_CHURCH'
where exists (select BuildingType from Buildings where BuildingType = 'BUILDING_STAVE_CHURCH');

insert or ignore into MutuallyExclusiveBuildings
	(Building,										MutuallyExclusiveBuilding)
select
	'BUILDING_STAVE_CHURCH',			'BUILDING_HD_ALCHEMY_ROOM'
where exists (select BuildingType from Buildings where BuildingType = 'BUILDING_STAVE_CHURCH');

insert or ignore into MutuallyExclusiveBuildings
	(Building,										MutuallyExclusiveBuilding)
select
	'BUILDING_PRASAT',						'BUILDING_HD_ALCHEMY_ROOM'
where exists (select BuildingType from Buildings where BuildingType = 'BUILDING_PRASAT');

insert or ignore into BuildingPrereqs
	(Building,										PrereqBuilding)
values
	('BUILDING_HD_ALCHEMY_ROOM',	'BUILDING_SHRINE');

insert or ignore into BuildingPrereqs
	(Building,	PrereqBuilding)
select
	Building,		'BUILDING_HD_ALCHEMY_ROOM'
from BuildingPrereqs where PrereqBuilding = 'BUILDING_TEMPLE';

insert or replace into Building_GreatPersonPoints
	(BuildingType,											GreatPersonClassType,							PointsPerTurn)
values
	('BUILDING_HD_ALCHEMY_ROOM',				'GREAT_PERSON_CLASS_PROPHET',			1),
	('BUILDING_HD_ALCHEMY_ROOM',				'GREAT_PERSON_CLASS_SCIENTIST',		1);

insert or replace into Building_GreatWorks
	(BuildingType,										GreatWorkSlotType,						NumSlots)
values
	('BUILDING_HD_ALCHEMY_ROOM',			'GREATWORKSLOT_WRITING',			1);

insert or ignore into Traits
	(TraitType,																		Name)
values
	('TRAIT_LEADER_BUILDING_EL_ESCORIAL_PALACE',	'LOC_BUILDING_EL_ESCORIAL_PALACE_NAME');

insert or replace into LeaderTraits
	(LeaderType,							TraitType)
values
	('LEADER_PHILIP_II',			'TRAIT_LEADER_BUILDING_EL_ESCORIAL_PALACE');

insert or ignore into Buildings
	(BuildingType, Name, Description, PrereqDistrict, Cost, Maintenance, TraitType, AdvisorType, UnlocksGovernmentPolicy, GovernmentTierRequirement)
values
	('BUILDING_EL_ESCORIAL_PALACE',	'LOC_BUILDING_EL_ESCORIAL_PALACE_NAME', 'LOC_BUILDING_EL_ESCORIAL_PALACE_DESCRIPTION',
	'DISTRICT_GOVERNMENT', 150, 1, 
	'TRAIT_LEADER_BUILDING_EL_ESCORIAL_PALACE', 'ADVISOR_GENERIC', 1, 'Tier1');

insert or replace into Building_GreatPersonPoints
	(BuildingType,										GreatPersonClassType,							PointsPerTurn)
values
	('BUILDING_EL_ESCORIAL_PALACE',		'GREAT_PERSON_CLASS_PROPHET',			1),
	('BUILDING_EL_ESCORIAL_PALACE',		'GREAT_PERSON_CLASS_WRITER',			1),
	('BUILDING_EL_ESCORIAL_PALACE',		'GREAT_PERSON_CLASS_ARTIST',			1);

insert or replace into Building_GreatWorks
	(BuildingType,										GreatWorkSlotType,						NumSlots)
values
	('BUILDING_EL_ESCORIAL_PALACE',		'GREATWORKSLOT_RELIC',				2),
	('BUILDING_EL_ESCORIAL_PALACE',		'GREATWORKSLOT_WRITING',			2),
	('BUILDING_EL_ESCORIAL_PALACE',		'GREATWORKSLOT_ART',					2);

insert or replace into MomentIllustrations
	(MomentIllustrationType, 								MomentDataType,					GameDataType,																	Texture)
values
	('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING',	'BUILDING_EL_ESCORIAL_PALACE',								'BUILDING_EL_ESCORIAL_PALACE_MOMENT.dds'),
	('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING',	'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',	'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS_MONMENT.dds'),
	('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING',	'BUILDING_HD_MARANI_CELLAR',									'BUILDING_HD_MARANI_CELLAR_MONMENT.dds');

-- 电子厂 & 互联网公司
	-- 删除原版电子厂
update Buildings set InternalOnly = 1, PrereqTech = null, TraitType = null, RegionalRange = 0 where BuildingType = 'BUILDING_ELECTRONICS_FACTORY';
delete from BuildingReplaces where CivUniqueBuildingType = 'BUILDING_ELECTRONICS_FACTORY';
delete from Building_YieldChangesBonusWithPower where BuildingType = 'BUILDING_ELECTRONICS_FACTORY';
delete from BuildingModifiers where BuildingType = 'BUILDING_ELECTRONICS_FACTORY';
delete from MomentIllustrations where GameDataType = 'BUILDING_ELECTRONICS_FACTORY';

insert or replace into Buildings
	(BuildingType,                      PrereqDistrict,             PrereqTech,         Cost, Maintenance, CitizenSlots, PurchaseYield, AdvisorType,       Name,                                       Description)
values
	('BUILDING_HD_ELECTRONICS_FACTORY', 'DISTRICT_INDUSTRIAL_ZONE', 'TECH_ELECTRICITY',	400,	7,					 1,						 'YIELD_GOLD',  'ADVISOR_GENERIC', 'LOC_BUILDING_HD_ELECTRONICS_FACTORY_NAME', 'LOC_BUILDING_HD_ELECTRONICS_FACTORY_DESCRIPTION'),
	('BUILDING_HD_INTERNET_COMPANY', 		'DISTRICT_INDUSTRIAL_ZONE', 'TECH_INTERNET_HD',	600,	10,					 1,						 'YIELD_GOLD',  'ADVISOR_CULTURE', 'LOC_BUILDING_HD_INTERNET_COMPANY_NAME',    'LOC_BUILDING_HD_INTERNET_COMPANY_DESCRIPTION');

update Buildings set Description = 'LOC_BUILDING_HD_INTERNET_COMPANY_MONOPOLY_DESCRIPTION'
	where BuildingType = 'BUILDING_HD_INTERNET_COMPANY' and exists (select GreatWorkSlotType from GreatWorkSlotTypes where GreatWorkSlotType = 'GREATWORKSLOT_PRODUCT');

insert or replace into MutuallyExclusiveBuildings
	(Building,													MutuallyExclusiveBuilding)
values
	('BUILDING_FACTORY',								'BUILDING_HD_ELECTRONICS_FACTORY'),
	('BUILDING_HD_ELECTRONICS_FACTORY',	'BUILDING_FACTORY'),

	('BUILDING_HD_INTERNET_COMPANY',		'BUILDING_COAL_POWER_PLANT'),
	('BUILDING_HD_INTERNET_COMPANY',		'BUILDING_FOSSIL_FUEL_POWER_PLANT'),
	('BUILDING_HD_INTERNET_COMPANY',		'BUILDING_POWER_PLANT'),
	('BUILDING_COAL_POWER_PLANT',				'BUILDING_HD_INTERNET_COMPANY'),
	('BUILDING_FOSSIL_FUEL_POWER_PLANT','BUILDING_HD_INTERNET_COMPANY'),
	('BUILDING_POWER_PLANT',						'BUILDING_HD_INTERNET_COMPANY');

insert or replace into Building_YieldChanges
	(BuildingType,											YieldType,					YieldChange)
values
	('BUILDING_HD_ELECTRONICS_FACTORY',	'YIELD_SCIENCE',		2),
	('BUILDING_HD_ELECTRONICS_FACTORY',	'YIELD_CULTURE',		2),
	('BUILDING_HD_ELECTRONICS_FACTORY',	'YIELD_PRODUCTION',	2),
	('BUILDING_HD_INTERNET_COMPANY',		'YIELD_SCIENCE',		5),
	('BUILDING_HD_INTERNET_COMPANY',		'YIELD_CULTURE',		5);

insert or replace into BuildingPrereqs
	(Building,													PrereqBuilding)
values
	('BUILDING_HD_ELECTRONICS_FACTORY',	'BUILDING_WORKSHOP'),
	('BUILDING_COAL_POWER_PLANT',				'BUILDING_HD_ELECTRONICS_FACTORY'),
	('BUILDING_FOSSIL_FUEL_POWER_PLANT','BUILDING_HD_ELECTRONICS_FACTORY'),
	('BUILDING_POWER_PLANT',						'BUILDING_HD_ELECTRONICS_FACTORY'),
	('BUILDING_HD_INTERNET_COMPANY',		'BUILDING_FACTORY'),
	('BUILDING_HD_INTERNET_COMPANY',		'BUILDING_HD_ELECTRONICS_FACTORY'),
	('BUILDING_RUHR_VALLEY',						'BUILDING_HD_ELECTRONICS_FACTORY');

insert or replace into Building_CitizenYieldChanges
	(BuildingType,                  			YieldType,          YieldChange)
values
	('BUILDING_HD_ELECTRONICS_FACTORY',   'YIELD_PRODUCTION', 1),
	('BUILDING_HD_ELECTRONICS_FACTORY',   'YIELD_GOLD',       -1),
	('BUILDING_HD_INTERNET_COMPANY',   		'YIELD_PRODUCTION', 1),
	('BUILDING_HD_INTERNET_COMPANY',   		'YIELD_SCIENCE',    1),
	('BUILDING_HD_INTERNET_COMPANY',   		'YIELD_CULTURE',    1),
	('BUILDING_HD_INTERNET_COMPANY',   		'YIELD_GOLD',       -1);

-- 伟人点
insert or replace into Building_GreatPersonPoints
	(BuildingType,													GreatPersonClassType,							PointsPerTurn)
values
	('BUILDING_HD_ELECTRONICS_FACTORY',     'GREAT_PERSON_CLASS_ENGINEER',		1),
	('BUILDING_HD_INTERNET_COMPANY',     		'GREAT_PERSON_CLASS_ENGINEER',		1);

-- 巨作槽位
insert or replace into Building_GreatWorks
	(BuildingType,										GreatWorkSlotType,				NumSlots)
select
    'BUILDING_HD_INTERNET_COMPANY', 'GREATWORKSLOT_PRODUCT',  3
where exists (select GreatWorkSlotType from GreatWorkSlotTypes where GreatWorkSlotType = 'GREATWORKSLOT_PRODUCT');

-- 耗电
insert or replace into Buildings_XP2
  (BuildingType,                          RequiredPower)
values
	('BUILDING_HD_ELECTRONICS_FACTORY',     2),
	('BUILDING_HD_INTERNET_COMPANY',        5);

-- 如果存在JNR道场，则竖穴坑居下放通用建筑
delete from CivilizationTraits where CivilizationType = 'CIVILIZATION_JAPAN' and TraitType = 'TRAIT_CIVILIZATION_BUILDING_ELECTRONICS_FACTORY';

-- 李裪书院额外1著作槽位
insert or ignore into Types (Type, Kind)
	select 'BUILDING_SEOWON', 'KIND_BUILDING'
where exists (select LeaderType from Leaders where LeaderType = 'LEADER_SEJONG');

insert or ignore into Buildings (BuildingType, Name, PrereqDistrict, Cost, Maintenance, AdvisorType, MustPurchase, InternalOnly)
	select 'BUILDING_SEOWON', 'LOC_BUILDING_SEOWON_NAME', 'DISTRICT_CAMPUS', 0, 0, 'ADVISOR_GENERIC', 1, 1
where exists (select LeaderType from Leaders where LeaderType = 'LEADER_SEJONG');

insert or replace into Buildings_XP2 (BuildingType, Pillage)
	select 'BUILDING_SEOWON',	0
where exists (select LeaderType from Leaders where LeaderType = 'LEADER_SEJONG');

insert or replace into Building_GreatWorks (BuildingType, GreatWorkSlotType, NumSlots)
	select 'BUILDING_SEOWON', 'GREATWORKSLOT_WRITING',	1
where exists (select LeaderType from Leaders where LeaderType = 'LEADER_SEJONG');

insert or replace into HD_DUMMY_BUILDINGS (BuildingType) select BuildingType
	from Buildings where BuildingType in ('BUILDING_SEOWON');

insert or ignore into Traits (TraitType, Name, Description) values
	('TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',	'LOC_TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS_NAME', 	'LOC_TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS_DESCRIPTION'),
	('TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR',									'LOC_TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR_NAME', 									'LOC_TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR_DESCRIPTION');

insert or ignore into CivilizationTraits
	(CivilizationType,          TraitType)
values
	('CIVILIZATION_AMERICA',    'TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS'),
	('CIVILIZATION_GEORGIA',    'TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR');

insert or ignore into Buildings
	(BuildingType,			                        				PrereqDistrict,				    PrereqCivic,											Cost,	Maintenance,    PurchaseYield,		AdvisorType,					Name,								                    									Description)
values
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',	        		'DISTRICT_GOVERNMENT',		'CIVIC_LEAGUE_OF_NATIONS_HD',			600,	7,							null,							'ADVISOR_GENERIC',		'LOC_BUILDING_HD_REGIONAL_COUNCIL_CENTER_NAME',		    		'LOC_BUILDING_HD_REGIONAL_COUNCIL_CENTER_DESCRIPTION'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'DISTRICT_GOVERNMENT',		'CIVIC_SCORCHED_EARTH',						600,	7,							null,							'ADVISOR_GENERIC',		'LOC_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS_NAME',			'LOC_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS_DESCRIPTION'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',	        			'DISTRICT_GOVERNMENT',		'CIVIC_HUMAN_RIGHTS_HD',					600,	7,							null,							'ADVISOR_CULTURE',		'LOC_BUILDING_HD_HUMAN_RIGHTS_COUNCIL_NAME',		    			'LOC_BUILDING_HD_HUMAN_RIGHTS_COUNCIL_DESCRIPTION'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'DISTRICT_GOVERNMENT',		'CIVIC_SCORCHED_EARTH',						600,	7,							null,							'ADVISOR_CONQUEST',		'LOC_BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSES_NAME',			'LOC_BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE_DESCRIPTION');
update Buildings set TraitType = 'TRAIT_CIVILIZATION_BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS' where BuildingType = 'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS';
update Buildings set TraitType = 'TRAIT_CIVILIZATION_BUILDING_HD_MARANI_CELLAR' where BuildingType = 'BUILDING_HD_MARANI_CELLAR';

insert or ignore into BuildingPrereqs
	(Building, 																					PrereqBuilding)
values
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',							'BUILDING_GOV_CITYSTATES'),
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',							'BUILDING_GOV_SPIES'),
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',							'BUILDING_GOV_FAITH'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'BUILDING_GOV_CITYSTATES'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'BUILDING_GOV_SPIES'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'BUILDING_GOV_FAITH'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',								'BUILDING_GOV_CITYSTATES'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',								'BUILDING_GOV_SPIES'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',								'BUILDING_GOV_FAITH'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'BUILDING_GOV_CITYSTATES'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'BUILDING_GOV_SPIES'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'BUILDING_GOV_FAITH');

insert or replace into MutuallyExclusiveBuildings
	(Building,																					MutuallyExclusiveBuilding)
values
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',							'BUILDING_HD_HUMAN_RIGHTS_COUNCIL'),
	('BUILDING_HD_REGIONAL_COUNCIL_CENTER',							'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'BUILDING_HD_HUMAN_RIGHTS_COUNCIL'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',				'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',								'BUILDING_HD_REGIONAL_COUNCIL_CENTER'),
	('BUILDING_HD_HUMAN_RIGHTS_COUNCIL',								'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'BUILDING_HD_REGIONAL_COUNCIL_CENTER'),
	('BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE',				'BUILDING_HD_HUMAN_RIGHTS_COUNCIL');

insert or ignore into BuildingReplaces
	(CivUniqueBuildingType,												ReplacesBuildingType)
values
	('BUILDING_HD_MARANI_CELLAR',	'BUILDING_GRANARY'),
	('BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',	'BUILDING_HD_REGIONAL_COUNCIL_CENTER');

-- 开启外交区则改为外交区建筑
update Buildings set PrereqDistrict = 'DISTRICT_DIPLOMATIC_QUARTER' where BuildingType in (
	'BUILDING_HD_REGIONAL_COUNCIL_CENTER',
	'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',
	'BUILDING_HD_HUMAN_RIGHTS_COUNCIL',
	'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'
) and exists (select DistrictType from Districts where DistrictType = 'DISTRICT_DIPLOMATIC_QUARTER');

delete from BuildingPrereqs where Building in (
	'BUILDING_HD_REGIONAL_COUNCIL_CENTER',
	'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',
	'BUILDING_HD_HUMAN_RIGHTS_COUNCIL',
	'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'
) and exists (select DistrictType from Districts where DistrictType = 'DISTRICT_DIPLOMATIC_QUARTER');

insert or ignore into BuildingPrereqs
	(Building, PrereqBuilding)
select
	BuildingType, 'BUILDING_CHANCERY'
from Buildings where BuildingType in (
	'BUILDING_HD_REGIONAL_COUNCIL_CENTER',
	'BUILDING_HD_WORLD_PARLIAMENT_HEADQUARTERS',
	'BUILDING_HD_HUMAN_RIGHTS_COUNCIL',
	'BUILDING_HD_MINISTRY_OF_NATIONAL_DEFENSE'
) and exists (select DistrictType from Districts where DistrictType = 'DISTRICT_DIPLOMATIC_QUARTER');
update Buildings set MaxPlayerInstances = 1 where PrereqDistrict = 'DISTRICT_DIPLOMATIC_QUARTER';
update Buildings set MaxPlayerInstances = 3 where BuildingType in ('BUILDING_CONSULATE', 'BUILDING_CHANCERY');

-- 伊斯兰大学
delete from BuildingReplaces where CivUniqueBuildingType = 'BUILDING_MADRASA';

insert or replace into MutuallyExclusiveBuildings (Building, MutuallyExclusiveBuilding) values
	('BUILDING_MADRASA', 'BUILDING_UNIVERSITY'),
	('BUILDING_UNIVERSITY', 'BUILDING_MADRASA');

insert or ignore into BuildingPrereqs (Building, PrereqBuilding) select
	Building, 'BUILDING_MADRASA'
from BuildingPrereqs where PrereqBuilding = 'BUILDING_UNIVERSITY';