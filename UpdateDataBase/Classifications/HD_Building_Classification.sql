insert or ignore into HD_BuildingClassificationTypes (BuildingClassificationType, SortIndex) values
  ('BUILDING_CLASSIFICATION_TRANSPORTATION',    0),
  ('BUILDING_CLASSIFICATION_PALACE_AND_CASTLE', 1);

update HD_BuildingClassificationTypes set Name = 'LOC_' || BuildingClassificationType || '_NAME' where Name is NULL;

-- 交通设施
insert or ignore into HD_Building_Classification (BuildingType, BuildingClassificationType) select
  BuildingType, 'BUILDING_CLASSIFICATION_TRANSPORTATION'
from Buildings where BuildingType in (
  'BUILDING_HD_BUS_STOP',
  'BUILDING_JNR_TRANSIT_HUB',
  'BUILDING_SEAPORT',
  'BUILDING_JNR_OFFSHORE_TERMINAL',
  'BUILDING_AIRPORT'
);

insert or ignore into HD_Building_Classification (BuildingType, BuildingClassificationType) select
  BuildingType, 'BUILDING_CLASSIFICATION_TRANSPORTATION'
from Buildings_XP2 where Bridge = 1 or CanalWonder = 1;

-- 宫殿城堡
insert or ignore into HD_Building_Classification (BuildingType, BuildingClassificationType) select
  BuildingType, 'BUILDING_CLASSIFICATION_PALACE_AND_CASTLE'
from Buildings where BuildingType in (
  'BUILDING_APADANA',
  'BUILDING_ALHAMBRA',
  'BUILDING_POTALA_PALACE',
  'BUILDING_KILWA_KISIWANI',
  'BUILDING_MONT_ST_MICHEL',
  'BUILDING_TAJ_MAHAL',
  'BUILDING_PHANTA_TEMPLE_OF_HEAVEN',
  'BUILDING_FORBIDDEN_CITY',
  'BUILDING_NEUSCHWANSTEIN',
  'NAT_WONDER_CL_CITADEL'
);