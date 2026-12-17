/* CyberSense SQL demo: simulate database ransomware on NorthbridgeBank.

   SAFE BY CONSTRUCTION: it touches only the NorthbridgeBank database, which the
   Friday reset job regenerates from nothing, and it refuses to run anywhere else.

   What it does, the way an in-database ransomware does it: every human-readable
   text column is overwritten in place with random bytes (CRYPT_GEN_RANDOM), so the
   rows survive, the tables and pages stay structurally valid, and SQL Server still
   opens the database, but a SELECT shows garbled glyphs instead of names, memos and
   documents. A ransom-note table is added (clearly marked as a demo).

   Tokens (replaced by Invoke-SqlFile.ps1):
     __PERCENT__   share of each table's rows to overwrite (1-100)
     __HOSTNAME__  the computer this must run on (guard) */
SET NOCOUNT ON;
USE master;
IF DB_ID(N'NorthbridgeBank') IS NULL
  THROW 50001, 'NorthbridgeBank does not exist: run the reset job first.', 1;
IF CAST(SERVERPROPERTY('MachineName') AS nvarchar(128)) <> N'__HOSTNAME__'
  THROW 50002, 'Refusing: this is not the demo SQL server.', 1;
ALTER DATABASE NorthbridgeBank SET READ_WRITE WITH ROLLBACK IMMEDIATE;
GO
USE NorthbridgeBank;
IF EXISTS (SELECT 1 FROM dbo.DemoStatus WHERE State = N'ENCRYPTED' AND ChangedAt > (SELECT MAX(ChangedAt) FROM dbo.DemoStatus WHERE State = N'CLEAN'))
  RAISERROR('NorthbridgeBank is already encrypted since the last reset; encrypting again.', 0, 1) WITH NOWAIT;
GO
DROP TABLE IF EXISTS dbo.README_RESTORE_YOUR_DATA;
CREATE TABLE dbo.README_RESTORE_YOUR_DATA (Note nvarchar(4000) NOT NULL);
INSERT dbo.README_RESTORE_YOUR_DATA VALUES (
 N'*** CYBERSENSE DEMONSTRATION - SIMULATED RANSOMWARE ***' + NCHAR(13) + NCHAR(10) +
 N'Every customer, transaction and document in NorthbridgeBank was overwritten with random bytes at '
 + CONVERT(nvarchar(30), SYSDATETIME(), 120) + N' by the scheduled demo job (Ansible: CyberSense SQL - Corrupt).' + NCHAR(13) + NCHAR(10) +
 N'Nothing was sent anywhere and there is no ransom. Recover from the last snapshot CyberSense marked clean, or wait for the Friday reset.');
GO
/* Overwrite in key-range batches so the log stays small (SIMPLE recovery). */
DECLARE @pct int = __PERCENT__, @step int = 50000, @lo bigint, @hi bigint, @max bigint, @n bigint;

-- Customers: names, contact details and the advisor note
SELECT @lo = 0, @max = MAX(CustomerID) FROM dbo.Customers;
WHILE @lo < @max
BEGIN
  SET @hi = @lo + @step;
  UPDATE dbo.Customers SET
    FirstName   = CONVERT(nvarchar(40),  CRYPT_GEN_RANDOM(2 * LEN(FirstName))),
    LastName    = CONVERT(nvarchar(40),  CRYPT_GEN_RANDOM(2 * LEN(LastName))),
    Email       = CONVERT(nvarchar(120), CRYPT_GEN_RANDOM(2 * LEN(Email))),
    Street      = CONVERT(nvarchar(80),  CRYPT_GEN_RANDOM(2 * LEN(Street))),
    City        = CONVERT(nvarchar(40),  CRYPT_GEN_RANDOM(2 * LEN(City))),
    AdvisorNote = CONVERT(nvarchar(400), CRYPT_GEN_RANDOM(2 * LEN(AdvisorNote)))
  WHERE CustomerID > @lo AND CustomerID <= @hi AND CustomerID % 100 < @pct;
  SET @lo = @hi;
END
CHECKPOINT;
RAISERROR('customers overwritten', 0, 1) WITH NOWAIT;

-- Branches and accounts
UPDATE dbo.Branches SET BranchName = CONVERT(nvarchar(80), CRYPT_GEN_RANDOM(2 * LEN(BranchName))),
                        Manager    = CONVERT(nvarchar(90), CRYPT_GEN_RANDOM(2 * LEN(Manager)));
UPDATE dbo.Accounts SET IBAN = CONVERT(varchar(34), CRYPT_GEN_RANDOM(LEN(IBAN))) WHERE AccountID % 100 < @pct;
CHECKPOINT;
RAISERROR('branches and accounts overwritten', 0, 1) WITH NOWAIT;

-- Transactions: merchant and memo
SELECT @lo = 0, @max = MAX(TxnID), @step = 250000 FROM dbo.Transactions;
WHILE @lo < @max
BEGIN
  SET @hi = @lo + @step;
  UPDATE dbo.Transactions SET
    Merchant = CONVERT(nvarchar(60),  CRYPT_GEN_RANDOM(2 * LEN(Merchant))),
    Memo     = CONVERT(nvarchar(400), CRYPT_GEN_RANDOM(2 * LEN(Memo)))
  WHERE TxnID > @lo AND TxnID <= @hi AND TxnID % 100 < @pct;
  SET @lo = @hi;
  CHECKPOINT;
END
RAISERROR('transactions overwritten', 0, 1) WITH NOWAIT;

-- Documents: title and body (the bulk of the database)
SELECT @lo = 0, @max = MAX(DocID), @step = 20000 FROM dbo.Documents;
WHILE @lo < @max
BEGIN
  SET @hi = @lo + @step;
  UPDATE dbo.Documents SET
    Title = CONVERT(nvarchar(200), CRYPT_GEN_RANDOM(2 * LEN(Title))),
    -- DATALENGTH of nvarchar(max) is bigint; CRYPT_GEN_RANDOM takes an int of at most 8000.
    Body  = CONVERT(nvarchar(max), CRYPT_GEN_RANDOM(CAST(CASE WHEN DATALENGTH(Body) > 8000 THEN 8000 ELSE DATALENGTH(Body) END AS int)))
          + CASE WHEN DATALENGTH(Body) > 8000
                 THEN CONVERT(nvarchar(max), CRYPT_GEN_RANDOM(CAST(CASE WHEN DATALENGTH(Body) > 16000 THEN 8000 ELSE DATALENGTH(Body) - 8000 END AS int)))
                 ELSE N'' END
  WHERE DocID > @lo AND DocID <= @hi AND DocID % 100 < @pct;
  SET @lo = @hi;
  IF (@lo / @step) % 10 = 0
  BEGIN
    CHECKPOINT;
    SET @n = @lo;
    RAISERROR('documents overwritten up to id %I64d of %I64d', 0, 1, @n, @max) WITH NOWAIT;
  END
END
GO
INSERT dbo.DemoStatus(State, Detail) VALUES (N'ENCRYPTED', N'Simulated ransomware: __PERCENT__% of rows in every table overwritten with random bytes by the Saturday job.');
CHECKPOINT;
GO
USE master;
ALTER DATABASE NorthbridgeBank SET READ_ONLY WITH ROLLBACK IMMEDIATE;
RAISERROR('NorthbridgeBank is ENCRYPTED and READ_ONLY', 0, 1) WITH NOWAIT;
GO
