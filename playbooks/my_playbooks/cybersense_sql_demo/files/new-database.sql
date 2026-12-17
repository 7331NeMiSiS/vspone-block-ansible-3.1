/* CyberSense SQL demo: build a fresh NorthbridgeBank database full of human-readable data.

   Northbridge Capital is the fictional bank of the kaname.lab demo directory. Every
   name, address, memo and document below is random words from the dictionaries in
   this file: nothing is real.

   Tokens (replaced by Invoke-SqlFile.ps1):
     __TARGET_GB__  stop adding documents once the data file holds this many GB (>= 10)
     __DATA_DIR__   folder for the .mdf  (on the CyberSense-scanned volume)
     __LOG_DIR__    folder for the .ldf  (same volume)

   The old database is dropped first, so this is also the weekly "reset".
   At the end the database is CHECKPOINTed and set READ_ONLY, so the array snapshot
   CyberSense takes sees a consistent file rather than a live one mid-write. */
SET NOCOUNT ON;
USE master;
IF DB_ID(N'NorthbridgeBank') IS NOT NULL
BEGIN
  -- After the Saturday job some pages are damaged; an OFFLINE or SUSPECT database
  -- cannot be set single-user, but it can still be dropped (its files are removed).
  IF (SELECT state_desc FROM sys.databases WHERE name = N'NorthbridgeBank') = N'ONLINE'
    ALTER DATABASE NorthbridgeBank SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
  DROP DATABASE NorthbridgeBank;
  RAISERROR('dropped the previous NorthbridgeBank', 0, 1) WITH NOWAIT;
END
GO
EXEC master.sys.xp_create_subdir N'__DATA_DIR__';
EXEC master.sys.xp_create_subdir N'__LOG_DIR__';
GO
CREATE DATABASE NorthbridgeBank
  ON  (NAME = NorthbridgeBank,     FILENAME = N'__DATA_DIR__\NorthbridgeBank.mdf',     SIZE = 2GB, FILEGROWTH = 1GB)
  LOG ON (NAME = NorthbridgeBank_log, FILENAME = N'__LOG_DIR__\NorthbridgeBank_log.ldf', SIZE = 2GB, FILEGROWTH = 1GB);
GO
ALTER DATABASE NorthbridgeBank SET RECOVERY SIMPLE;
ALTER DATABASE NorthbridgeBank SET PAGE_VERIFY CHECKSUM;
GO
USE NorthbridgeBank;
GO
CREATE SCHEMA dict;
GO
/* ---------- dictionaries ---------- */
CREATE TABLE dict.Words      (id int IDENTITY PRIMARY KEY, w nvarchar(40)  NOT NULL);
CREATE TABLE dict.FirstNames (id int IDENTITY PRIMARY KEY, w nvarchar(40)  NOT NULL);
CREATE TABLE dict.LastNames  (id int IDENTITY PRIMARY KEY, w nvarchar(40)  NOT NULL);
CREATE TABLE dict.Cities     (id int IDENTITY PRIMARY KEY, city nvarchar(40) NOT NULL, country nvarchar(40) NOT NULL);
CREATE TABLE dict.Streets    (id int IDENTITY PRIMARY KEY, w nvarchar(40)  NOT NULL);
CREATE TABLE dict.Merchants  (id int IDENTITY PRIMARY KEY, w nvarchar(60)  NOT NULL, category nvarchar(40) NOT NULL);
CREATE TABLE dict.Departments(id int IDENTITY PRIMARY KEY, w nvarchar(40)  NOT NULL);
CREATE TABLE dict.Sentences  (id int IDENTITY PRIMARY KEY, s nvarchar(400) NOT NULL);

INSERT dict.Words(w) SELECT value FROM STRING_SPLIT(N'account action advice agreement amount analysis annual answer approval approve april asset audit august balance bank basis behalf benefit board bond branch budget business buyer calendar call capital card cash century chain chair change charge check client close coffee committee company compliance condition confirm contract control corporate cost council country credit currency customer daily data deadline debit december decision delivery deposit desk detail director discount document draft due early equity estimate euro event exchange expense export factor february fee figure final finance fiscal fixed floor forecast forward fund future garden general global goal growth guarantee harbour holding house income index interest internal invoice january july june journal ledger legal letter level limit liquidity loan local london margin market march may meeting member memo merger method monday month morning mortgage net notice november number october offer office open operation option order owner partner payment pension period plan policy portfolio position premium price process product profit project property quarter rate receipt record region release rent report request reserve result return revenue review risk round salary sale saving schedule sector security september service settlement share signature solution source statement status stock strategy summary supplier support tax team term thursday ticket total trade transfer travel treasury trust tuesday update value vendor wednesday week window yield zone accurate active additional available careful central clear complete current direct early effective final formal friendly full green handwritten important kind large late local main monthly new next normal official open orange overdue partial pending personal plain previous primary private prompt public quiet quick recent regular remote safe second senior short simple small special standard strong subject sunny temporary total urgent usual valid warm weekly yearly able agree arrange arrive ask book bring build carry check collect compare complete continue deliver describe discuss explain finish follow forward handle include inform invite keep listen manage move note obtain offer organise pay plan prepare present print prove provide reach read receive record reduce remind renew repair reply report request review schedule send settle share sign sort start submit suggest supply transfer travel visit wait write morning afternoon evening tomorrow yesterday today friday saturday sunday spring summer autumn winter blue red silver golden river mountain island valley forest lake bridge tower station market square street avenue harbour airport',
                                         N' ');
INSERT dict.FirstNames(w) SELECT value FROM STRING_SPLIT(N'Aaron Abigail Adam Adrian Aisha Alan Albert Alice Amara Amelia Ana Andrea Anna Anton Arjun Astrid Ben Bianca Bram Carla Carlos Caroline Charlotte Chen Chloe Claire Daan Daniel David Diana Dimitri Elena Elif Ella Emil Emma Erik Eva Fatima Felix Femke Finn Freya Gabriel George Grace Hana Hannah Hector Henrik Hugo Ines Ingrid Isaac Isabel Ivan Jacob James Jan Jasmine Jens Johan Jonas Julia Kai Karin Kenji Laura Lars Lea Leon Liam Lina Lucas Lucia Luis Maja Marco Maria Mark Marta Mateo Maya Mia Michael Mila Nadia Nina Noah Nora Olivia Omar Oscar Paul Pieter Priya Rafael Rosa Ruben Sam Sara Sebastian Sofia Sven Tara Thomas Tim Ugo Valentina Victor Willem Yara Yusuf Zoe',
                                         N' ');
INSERT dict.LastNames(w) SELECT value FROM STRING_SPLIT(N'Andersen Baker Bakker Bauer Becker Bianchi Brouwer Brown Castro Clarke Costa Dekker Dubois Evans Fischer Fontaine Garcia Gonzalez Green Hall Hansen Hoffmann Hughes Jansen Johansson Jones Kaya Keller Khan Kim Klein Kowalski Kruger Larsen Laurent Lee Lindqvist Lopez Martin Meyer Moreau Muller Murphy Nair Nielsen Novak Okafor Olsen Park Peeters Petrov Popescu Ricci Roberts Rossi Russo Sato Schmidt Schneider Silva Smit Smith Suzuki Tanaka Taylor Thomas Vos Wagner Walker Weber Wilson Wright Yilmaz Young Zimmermann',
                                         N' ');
INSERT dict.Cities(city, country) VALUES
 (N'Amsterdam',N'Netherlands'),(N'Rotterdam',N'Netherlands'),(N'Utrecht',N'Netherlands'),(N'London',N'United Kingdom'),(N'Manchester',N'United Kingdom'),
 (N'Edinburgh',N'United Kingdom'),(N'Dublin',N'Ireland'),(N'Paris',N'France'),(N'Lyon',N'France'),(N'Berlin',N'Germany'),(N'Hamburg',N'Germany'),
 (N'Munich',N'Germany'),(N'Frankfurt',N'Germany'),(N'Zurich',N'Switzerland'),(N'Geneva',N'Switzerland'),(N'Vienna',N'Austria'),(N'Milan',N'Italy'),
 (N'Rome',N'Italy'),(N'Madrid',N'Spain'),(N'Barcelona',N'Spain'),(N'Lisbon',N'Portugal'),(N'Brussels',N'Belgium'),(N'Antwerp',N'Belgium'),
 (N'Copenhagen',N'Denmark'),(N'Stockholm',N'Sweden'),(N'Oslo',N'Norway'),(N'Helsinki',N'Finland'),(N'Warsaw',N'Poland'),(N'Prague',N'Czechia'),
 (N'Budapest',N'Hungary'),(N'Athens',N'Greece'),(N'Istanbul',N'Turkey'),(N'Dubai',N'United Arab Emirates'),(N'Johannesburg',N'South Africa'),
 (N'Cape Town',N'South Africa'),(N'Singapore',N'Singapore'),(N'Tokyo',N'Japan'),(N'Sydney',N'Australia'),(N'New York',N'United States'),(N'Toronto',N'Canada');
INSERT dict.Streets(w) SELECT value FROM STRING_SPLIT(N'Harbour Mill Station Church Market Bridge Garden Park Queen King Castle River Canal Orchard Meadow Elm Oak Linden Maple Willow Chestnut Beacon Victoria Albert Wharf Tower Abbey College Forge',
                                      N' ');
INSERT dict.Merchants(w, category) VALUES
 (N'Albert Grocers',N'Groceries'),(N'Harbour Fresh Market',N'Groceries'),(N'Corner Bakery',N'Groceries'),(N'Blue River Coffee',N'Dining'),
 (N'Golden Spoon Bistro',N'Dining'),(N'Station Noodle Bar',N'Dining'),(N'Northline Rail',N'Travel'),(N'SkyBridge Airways',N'Travel'),
 (N'City Taxi Co',N'Travel'),(N'Grand Canal Hotel',N'Travel'),(N'PowerGrid Energy',N'Utilities'),(N'ClearWater Utility',N'Utilities'),
 (N'FastFibre Broadband',N'Utilities'),(N'Meadow Pharmacy',N'Health'),(N'Lindenhof Clinic',N'Health'),(N'Oak Street Books',N'Shopping'),
 (N'Tower Electronics',N'Shopping'),(N'Willow Home Store',N'Shopping'),(N'Beacon Fuel',N'Transport'),(N'Castle Parking',N'Transport'),
 (N'Orchard Insurance',N'Insurance'),(N'Northbridge Mortgage',N'Housing'),(N'Riverside Rentals',N'Housing'),(N'Payroll Credit',N'Income'),
 (N'Tax Office Refund',N'Income'),(N'Abbey Gym',N'Leisure'),(N'Forge Cinema',N'Leisure'),(N'Victoria Theatre',N'Leisure');
INSERT dict.Departments(w) SELECT value FROM STRING_SPLIT(N'Finance Trading Risk Compliance Operations Treasury Retail Lending Payments Audit Legal Technology',
                                          N' ');
GO
/* Random picks are materialised into a temp table before any join: a NEWID() inside
   a join predicate is evaluated per candidate row and returns 0..n matches. */
DECLARE @nw int = (SELECT COUNT(*) FROM dict.Words);
SELECT TOP (20000) IDENTITY(int, 1, 1) AS sid INTO #s FROM sys.all_objects a CROSS JOIN sys.all_objects b;
SELECT s.sid, k.k, 1 + ABS(CHECKSUM(NEWID())) % @nw AS wid
INTO #sp
FROM #s s
CROSS APPLY (SELECT TOP (8 + ABS(CHECKSUM(NEWID(), s.sid)) % 11) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS k
             FROM sys.all_objects) k;
INSERT dict.Sentences(s)
SELECT UPPER(LEFT(x.s, 1)) + SUBSTRING(x.s, 2, 400) + N'.'
FROM (SELECT p.sid, STRING_AGG(w.w, N' ') WITHIN GROUP (ORDER BY p.k) AS s
      FROM #sp p JOIN dict.Words w ON w.id = p.wid GROUP BY p.sid) x;
DROP TABLE #s, #sp;
RAISERROR('dictionaries ready', 0, 1) WITH NOWAIT;
GO
/* ---------- the bank ---------- */
CREATE TABLE dbo.Branches (
  BranchID   int IDENTITY PRIMARY KEY,
  BranchName nvarchar(80)  NOT NULL,
  City       nvarchar(40)  NOT NULL,
  Country    nvarchar(40)  NOT NULL,
  Manager    nvarchar(90)  NOT NULL);
CREATE TABLE dbo.Customers (
  CustomerID int IDENTITY PRIMARY KEY,
  FirstName  nvarchar(40)  NOT NULL,
  LastName   nvarchar(40)  NOT NULL,
  Email      nvarchar(120) NOT NULL,
  Phone      varchar(20)   NOT NULL,
  Street     nvarchar(80)  NOT NULL,
  City       nvarchar(40)  NOT NULL,
  Country    nvarchar(40)  NOT NULL,
  Segment    nvarchar(20)  NOT NULL,
  JoinedOn   date          NOT NULL,
  AdvisorNote nvarchar(400) NOT NULL);
CREATE TABLE dbo.Accounts (
  AccountID   int IDENTITY PRIMARY KEY,
  CustomerID  int           NOT NULL,
  BranchID    int           NOT NULL,
  IBAN        varchar(34)   NOT NULL,
  AccountType nvarchar(20)  NOT NULL,
  Currency    char(3)       NOT NULL,
  Balance     decimal(18,2) NOT NULL,
  OpenedOn    date          NOT NULL);
CREATE TABLE dbo.Transactions (
  TxnID     bigint IDENTITY PRIMARY KEY,
  AccountID int           NOT NULL,
  TxnTime   datetime2(0)  NOT NULL,
  Amount    decimal(18,2) NOT NULL,
  Merchant  nvarchar(60)  NOT NULL,
  Category  nvarchar(40)  NOT NULL,
  Memo      nvarchar(400) NOT NULL);
CREATE TABLE dbo.Documents (
  DocID      int IDENTITY PRIMARY KEY,
  Department nvarchar(40)  NOT NULL,
  Author     nvarchar(90)  NOT NULL,
  Title      nvarchar(200) NOT NULL,
  CreatedOn  datetime2(0)  NOT NULL,
  Body       nvarchar(max) NOT NULL);
CREATE TABLE dbo.DemoStatus (
  ChangedAt datetime2(0)  NOT NULL DEFAULT SYSDATETIME(),
  State     nvarchar(20)  NOT NULL,
  Detail    nvarchar(400) NOT NULL);
GO
/* Branches */
INSERT dbo.Branches(BranchName, City, Country, Manager)
SELECT N'Northbridge ' + c.city + N' ' + v.suffix, c.city, c.country,
       (SELECT TOP 1 f.w FROM dict.FirstNames f WHERE c.id > 0 AND LEN(v.suffix) > 0 ORDER BY NEWID()) + N' ' + (SELECT TOP 1 l.w FROM dict.LastNames l WHERE c.id > 0 AND LEN(v.suffix) > 0 ORDER BY NEWID())
FROM dict.Cities c CROSS JOIN (VALUES (N'Central'), (N'Harbour'), (N'Private Banking')) v(suffix);
GO
/* Customers: 500,000 */
DECLARE @nf int = (SELECT COUNT(*) FROM dict.FirstNames), @nl int = (SELECT COUNT(*) FROM dict.LastNames),
        @nc int = (SELECT COUNT(*) FROM dict.Cities),     @nst int = (SELECT COUNT(*) FROM dict.Streets),
        @ns int = (SELECT COUNT(*) FROM dict.Sentences);
SELECT TOP (500000)
       1 + ABS(CHECKSUM(NEWID())) % @nf  AS f, 1 + ABS(CHECKSUM(NEWID())) % @nl AS l,
       1 + ABS(CHECKSUM(NEWID())) % @nc  AS c, 1 + ABS(CHECKSUM(NEWID())) % @nst AS st,
       1 + ABS(CHECKSUM(NEWID())) % @ns  AS s, ABS(CHECKSUM(NEWID())) % 100 AS seg,
       ABS(CHECKSUM(NEWID())) % 7300 AS age, 1 + ABS(CHECKSUM(NEWID())) % 240 AS hn,
       ABS(CHECKSUM(NEWID())) % 900000000 AS ph
INTO #c FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects d;
INSERT dbo.Customers WITH (TABLOCK) (FirstName, LastName, Email, Phone, Street, City, Country, Segment, JoinedOn, AdvisorNote)
SELECT f.w, l.w,
       LOWER(f.w + N'.' + l.w) + N'@example.com',
       '+31 6 ' + RIGHT('00000000' + CAST(r.ph AS varchar(9)), 8),
       CAST(r.hn AS nvarchar(5)) + N' ' + st.w + N' Street', c.city, c.country,
       CASE WHEN r.seg < 70 THEN N'Retail' WHEN r.seg < 90 THEN N'Premier' WHEN r.seg < 98 THEN N'Business' ELSE N'Private' END,
       DATEADD(day, -r.age, CAST(SYSDATETIME() AS date)), s.s
FROM #c r
JOIN dict.FirstNames f ON f.id = r.f JOIN dict.LastNames l ON l.id = r.l
JOIN dict.Cities c ON c.id = r.c JOIN dict.Streets st ON st.id = r.st JOIN dict.Sentences s ON s.id = r.s;
DROP TABLE #c;
RAISERROR('customers: 500000', 0, 1) WITH NOWAIT;
GO
/* Accounts: 750,000 */
DECLARE @nb int = (SELECT COUNT(*) FROM dbo.Branches);
INSERT dbo.Accounts WITH (TABLOCK) (CustomerID, BranchID, IBAN, AccountType, Currency, Balance, OpenedOn)
SELECT x.cust, x.br,
       'NL' + RIGHT('0' + CAST(x.chk AS varchar(2)), 2) + 'NBCB' + RIGHT('0000000000' + CAST(x.n AS varchar(10)), 10),
       CASE x.t WHEN 0 THEN N'Current' WHEN 1 THEN N'Savings' WHEN 2 THEN N'Mortgage' ELSE N'Investment' END,
       CASE WHEN x.cur < 80 THEN 'EUR' WHEN x.cur < 92 THEN 'GBP' WHEN x.cur < 97 THEN 'USD' ELSE 'CHF' END,
       CAST(x.bal AS decimal(18,2)) / 100, DATEADD(day, -x.age, CAST(SYSDATETIME() AS date))
FROM (SELECT TOP (750000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n,
             1 + ABS(CHECKSUM(NEWID())) % 500000 AS cust, 1 + ABS(CHECKSUM(NEWID())) % @nb AS br,
             10 + ABS(CHECKSUM(NEWID())) % 89 AS chk, ABS(CHECKSUM(NEWID())) % 4 AS t,
             ABS(CHECKSUM(NEWID())) % 100 AS cur, ABS(CHECKSUM(NEWID())) % 25000000 AS bal,
             ABS(CHECKSUM(NEWID())) % 7300 AS age
      FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects d) x;
RAISERROR('accounts: 750000', 0, 1) WITH NOWAIT;
GO
/* Transactions: 5,000,000 in batches of 500,000 */
DECLARE @nm int = (SELECT COUNT(*) FROM dict.Merchants), @ns int = (SELECT COUNT(*) FROM dict.Sentences), @b int = 0;
WHILE @b < 10
BEGIN
  SELECT TOP (500000) 1 + ABS(CHECKSUM(NEWID())) % 750000 AS acct, 1 + ABS(CHECKSUM(NEWID())) % @nm AS m,
         1 + ABS(CHECKSUM(NEWID())) % @ns AS s, ABS(CHECKSUM(NEWID())) % 31536000 AS secs,
         ABS(CHECKSUM(NEWID())) % 250000 AS amt
  INTO #t FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects d;
  INSERT dbo.Transactions WITH (TABLOCK) (AccountID, TxnTime, Amount, Merchant, Category, Memo)
  SELECT r.acct, DATEADD(second, -r.secs, SYSDATETIME()),
         CASE WHEN m.category = N'Income' THEN 1 ELSE -1 END * CAST(r.amt AS decimal(18,2)) / 100,
         m.w, m.category, s.s
  FROM #t r JOIN dict.Merchants m ON m.id = r.m JOIN dict.Sentences s ON s.id = r.s;
  DROP TABLE #t;
  SET @b += 1;
  CHECKPOINT;
  RAISERROR('transactions: %d of 10 batches', 0, 1, @b) WITH NOWAIT;
END
GO
/* Documents: memos and reports of 20-30 sentences each, until the data file
   holds __TARGET_GB__ GB of used pages. */
DECLARE @target_mb bigint = CAST(__TARGET_GB__ AS bigint) * 1024, @used_mb bigint = 0,
        @ns int = (SELECT COUNT(*) FROM dict.Sentences), @nd int = (SELECT COUNT(*) FROM dict.Departments),
        @nf int = (SELECT COUNT(*) FROM dict.FirstNames), @nl int = (SELECT COUNT(*) FROM dict.LastNames),
        @nw int = (SELECT COUNT(*) FROM dict.Words), @batch int = 0;
WHILE 1 = 1
BEGIN
  SELECT @used_mb = SUM(CAST(FILEPROPERTY(name, 'SpaceUsed') AS bigint)) * 8 / 1024 FROM sys.database_files WHERE type = 0;
  IF @used_mb >= @target_mb BREAK;
  SELECT TOP (20000) IDENTITY(int, 1, 1) AS d,
         1 + ABS(CHECKSUM(NEWID())) % @nd AS dep, 1 + ABS(CHECKSUM(NEWID())) % @nf AS f,
         1 + ABS(CHECKSUM(NEWID())) % @nl AS l,  1 + ABS(CHECKSUM(NEWID())) % @nw AS w1,
         1 + ABS(CHECKSUM(NEWID())) % @nw AS w2, 1 + ABS(CHECKSUM(NEWID())) % @nw AS w3,
         ABS(CHECKSUM(NEWID())) % 31536000 AS secs, 20 + ABS(CHECKSUM(NEWID())) % 11 AS nsent
  INTO #d FROM sys.all_objects a CROSS JOIN sys.all_objects b;
  SELECT d.d, k.k, 1 + ABS(CHECKSUM(NEWID())) % @ns AS s
  INTO #dp FROM #d d CROSS APPLY (SELECT TOP (d.nsent) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS k FROM sys.all_objects) k;
  INSERT dbo.Documents WITH (TABLOCK) (Department, Author, Title, CreatedOn, Body)
  SELECT dep.w, f.w + N' ' + l.w,
         dep.w + N' ' + CASE d.d % 4 WHEN 0 THEN N'memo' WHEN 1 THEN N'report' WHEN 2 THEN N'minutes' ELSE N'review' END
           + N': ' + UPPER(LEFT(w1.w, 1)) + SUBSTRING(w1.w, 2, 40) + N' ' + w2.w + N' ' + w3.w,
         DATEADD(second, -d.secs, SYSDATETIME()), b.body
  FROM #d d
  JOIN dict.Departments dep ON dep.id = d.dep JOIN dict.FirstNames f ON f.id = d.f JOIN dict.LastNames l ON l.id = d.l
  JOIN dict.Words w1 ON w1.id = d.w1 JOIN dict.Words w2 ON w2.id = d.w2 JOIN dict.Words w3 ON w3.id = d.w3
  JOIN (SELECT p.d, STRING_AGG(CAST(s.s AS nvarchar(max)), N' ') WITHIN GROUP (ORDER BY p.k) AS body
        FROM #dp p JOIN dict.Sentences s ON s.id = p.s GROUP BY p.d) b ON b.d = d.d;
  DROP TABLE #d, #dp;
  SET @batch += 1;
  IF @batch % 10 = 0
  BEGIN
    CHECKPOINT;
    RAISERROR('documents: batch %d, %I64d MB of %I64d MB used', 0, 1, @batch, @used_mb, @target_mb) WITH NOWAIT;
  END
END
RAISERROR('documents done: %I64d MB used', 0, 1, @used_mb) WITH NOWAIT;
GO
INSERT dbo.DemoStatus(State, Detail)
SELECT N'CLEAN', N'Fresh database generated by the Friday reset job: '
       + CAST((SELECT SUM(CAST(FILEPROPERTY(name, 'SpaceUsed') AS bigint)) * 8 / 1024 FROM sys.database_files WHERE type = 0) AS nvarchar(20))
       + N' MB of readable data.';
GO
CHECKPOINT;
GO
USE master;
ALTER DATABASE NorthbridgeBank SET READ_ONLY WITH ROLLBACK IMMEDIATE;
RAISERROR('NorthbridgeBank is CLEAN and READ_ONLY', 0, 1) WITH NOWAIT;
GO
