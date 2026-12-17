/* Print what a person looking at NorthbridgeBank sees: state, size and a few rows
   of each table. Used by the playbooks; presenters can run the same queries in SSMS. */
SET NOCOUNT ON;
IF DB_ID(N'NorthbridgeBank') IS NULL BEGIN PRINT 'NorthbridgeBank does not exist.'; RETURN; END
GO
USE NorthbridgeBank;
DECLARE @s nvarchar(max);
SELECT TOP 1 @s = State + N' since ' + CONVERT(nvarchar(19), ChangedAt, 120) + N' - ' + Detail FROM dbo.DemoStatus ORDER BY ChangedAt DESC;
PRINT N'State: ' + ISNULL(@s, N'?');
SELECT @s = CAST(SUM(CAST(FILEPROPERTY(name, 'SpaceUsed') AS bigint)) * 8 / 1024 AS nvarchar(20)) + N' MB used in the data file'
FROM sys.database_files WHERE type = 0;
PRINT @s;
-- Row counts from metadata: a COUNT(*) would read every page, and after the
-- Saturday job some pages are deliberately unreadable.
SELECT @s = N'Rows: ' + STRING_AGG(CAST(FORMAT(r.n, 'N0') + N' ' + LOWER(o.name) AS nvarchar(max)), N', ')
FROM (SELECT object_id, SUM(row_count) AS n FROM sys.dm_db_partition_stats WHERE index_id IN (0, 1) GROUP BY object_id) r
JOIN sys.objects o ON o.object_id = r.object_id
WHERE o.schema_id = SCHEMA_ID(N'dbo') AND o.name IN (N'Customers', N'Accounts', N'Transactions', N'Documents');
PRINT @s;
GO
USE NorthbridgeBank;
DECLARE @s nvarchar(max);
IF OBJECT_ID(N'dbo.README_RESTORE_YOUR_DATA') IS NOT NULL
BEGIN
  SELECT TOP 1 @s = Note FROM dbo.README_RESTORE_YOUR_DATA;
  PRINT N'--- dbo.README_RESTORE_YOUR_DATA ---'; PRINT @s;
END
GO
USE NorthbridgeBank;
DECLARE @s nvarchar(max);
PRINT N'--- SELECT TOP 5 FirstName, LastName, Email, City, AdvisorNote FROM dbo.Customers ---';
SELECT @s = STRING_AGG(CAST(FirstName + N' | ' + LastName + N' | ' + Email + N' | ' + City + N' | ' + LEFT(AdvisorNote, 80) AS nvarchar(max)), NCHAR(10))
FROM (SELECT TOP 5 * FROM dbo.Customers ORDER BY CustomerID) c;
PRINT @s;
GO
USE NorthbridgeBank;
DECLARE @s nvarchar(max);
PRINT N'--- SELECT TOP 5 TxnTime, Amount, Merchant, Memo FROM dbo.Transactions ---';
SELECT @s = STRING_AGG(CAST(CONVERT(nvarchar(19), TxnTime, 120) + N' | ' + CAST(Amount AS nvarchar(20)) + N' | ' + Merchant + N' | ' + LEFT(Memo, 80) AS nvarchar(max)), NCHAR(10))
FROM (SELECT TOP 5 * FROM dbo.Transactions ORDER BY TxnID) t;
PRINT @s;
GO
USE NorthbridgeBank;
DECLARE @s nvarchar(max);
PRINT N'--- SELECT TOP 3 Title, LEFT(Body, 160) FROM dbo.Documents ---';
SELECT @s = STRING_AGG(CAST(Title + N' | ' + LEFT(Body, 160) AS nvarchar(max)), NCHAR(10))
FROM (SELECT TOP 3 * FROM dbo.Documents ORDER BY DocID) d;
PRINT @s;
GO
