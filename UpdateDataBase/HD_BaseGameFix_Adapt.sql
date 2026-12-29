-- ============================================================================
-- 适配“原版bug修复”（创意工坊 3858639574）
-- 该模组在数据库建立时往 GlobalParameters 写入标记，没开启或关掉对应修复时没有这一行。
-- ============================================================================

-- 专家伟人点
-- 原版引擎把手动锁定的专家算两次、自动分配的只算一次，所以 District_CitizenGreatPersonPoints 填的是一半。
-- 修复后不管手动还是自动，每个专家都只算一次，这里改成完整数值（学院专家 2 -> 4）。
-- 之后新增的行照旧填一半，不用另外处理。
-- SpecialistYields.lua 和 ToolTipLoader_DL.lua 里的倍率按同一个标记切换。
update District_CitizenGreatPersonPoints set PointsPerTurn = PointsPerTurn * 2
where exists (select 1 from GlobalParameters where Name = 'BASEGAMEFIX_SPECIALIST_COUNT' and Value = '1');
