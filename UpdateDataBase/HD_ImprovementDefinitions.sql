-- 改良下放通用
update Improvements set TraitType = NULL where ImprovementType in ('IMPROVEMENT_FISHERY', 'IMPROVEMENT_CITY_PARK', 'IMPROVEMENT_MONASTERY', 'IMPROVEMENT_MAHAVIHARA', 'IMPROVEMENT_TRADING_DOME');

insert or ignore into Types (Type, Kind) values
	('TRAIT_CIVILIZATION_IMPROVEMENT_ROMAN_FORT',		'KIND_TRAIT'),
	('TRAIT_CIVILIZATION_IMPROVEMENT_LAND_POLDER',	'KIND_TRAIT'),
	('IMPROVEMENT_LAND_POLDER',											'KIND_IMPROVEMENT');
	
insert or replace into Traits (TraitType, Name) values
	('TRAIT_CIVILIZATION_IMPROVEMENT_ROMAN_FORT',		'LOC_IMPROVEMENT_ROMAN_FORT_NAME'),
	('TRAIT_CIVILIZATION_IMPROVEMENT_LAND_POLDER',	'LOC_IMPROVEMENT_LAND_POLDER_NAME');

insert or replace into Improvements (ImprovementType, Name, PrereqCivic, PrereqTech, Buildable, Description, PlunderType, PlunderAmount, Icon, TraitType, Housing, TilesRequired) values
	('IMPROVEMENT_LAND_POLDER', 'LOC_IMPROVEMENT_LAND_POLDER_NAME', NULL, NULL, 1, 'LOC_IMPROVEMENT_LAND_POLDER_DESCRIPTION', 'PLUNDER_FAITH', 25, 'ICON_IMPROVEMENT_LAND_POLDER', 'TRAIT_CIVILIZATION_IMPROVEMENT_LAND_POLDER', 1, 2);

insert or ignore into Improvement_ValidBuildUnits (ImprovementType, UnitType) values
	('IMPROVEMENT_LAND_POLDER',	'UNIT_BUILDER');

insert or ignore into CivilizationTraits (CivilizationType, TraitType) values
	('CIVILIZATION_NETHERLANDS', 'TRAIT_CIVILIZATION_IMPROVEMENT_LAND_POLDER');

insert or ignore into MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) values
	('MOMENT_ILLUSTRATION_UNIQUE_IMPROVEMENT', 'MOMENT_DATA_IMPROVEMENT', 'IMPROVEMENT_LAND_POLDER', 'Moment_Infrastructure_Netherlands.dds');

update Improvements set TraitType = 'TRAIT_CIVILIZATION_IMPROVEMENT_ROMAN_FORT' where ImprovementType = 'IMPROVEMENT_ROMAN_FORT';