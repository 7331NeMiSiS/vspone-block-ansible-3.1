# CyberSense SQL demo, stage 2: damage data pages in the .mdf the way file-level
# ransomware does (it encrypts blocks of the file, not rows through SQL Server).
#
# Stage 1 (corrupt-database.sql) rewrote the rows through SQL Server, which keeps
# every page valid: CyberSense scanned that as Clean. This stage takes the database
# offline and overwrites the BODY of a share of the data pages of the two biggest
# tables with random bytes, keeping each page's 96-byte header. The file and its
# structure stay; the page checksums no longer match. SQL Server still opens the
# database, and a query that touches a damaged page fails with error 824.
#
# Guards: only NorthbridgeBank, only on the demo server, only pages that belong to
# dbo.Documents and dbo.Transactions (never system or allocation pages).
param(
  [int]    $Percent  = 10,                 # share of those tables' pages to damage
  [string] $Expected = 'SQLCS01',          # the demo server's computer name
  [string] $Database = 'NorthbridgeBank'   # the demo database (the air-gap demo uses its own)
)
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne $Expected) { throw "Refusing: this is $env:COMPUTERNAME, not the demo server $Expected." }
if ($Percent -lt 1 -or $Percent -gt 100) { throw "Percent must be 1-100" }

function Invoke-Sql([string]$q, [string]$db = 'master') {
  $cn = New-Object System.Data.SqlClient.SqlConnection "Server=.;Database=$db;Integrated Security=True;TrustServerCertificate=True;Application Name=cybersense-sql-demo"
  $cn.Open()
  try { $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 0; $cmd.CommandText = $q
        $t = New-Object System.Data.DataTable; $t.Load($cmd.ExecuteReader()); ,$t }
  finally { $cn.Close() }
}

$mdf = (Invoke-Sql "SELECT physical_name FROM sys.master_files WHERE database_id = DB_ID(N'$Database') AND type = 0 AND file_id = 1").Rows[0].physical_name
if (-not $mdf) { throw "$Database does not exist" }

# Data pages of the two big tables, excluding IAM pages. Chosen at random.
$pages = Invoke-Sql @"
SELECT allocated_page_page_id AS p
FROM sys.dm_db_database_page_allocations(DB_ID(N'$Database'), OBJECT_ID(N'$Database.dbo.Documents'), NULL, NULL, 'LIMITED')
WHERE is_allocated = 1 AND is_iam_page = 0 AND allocated_page_file_id = 1 AND ABS(CHECKSUM(NEWID())) % 100 < $Percent
UNION ALL
SELECT allocated_page_page_id
FROM sys.dm_db_database_page_allocations(DB_ID(N'$Database'), OBJECT_ID(N'$Database.dbo.Transactions'), NULL, NULL, 'LIMITED')
WHERE is_allocated = 1 AND is_iam_page = 0 AND allocated_page_file_id = 1 AND ABS(CHECKSUM(NEWID())) % 100 < $Percent
"@ $Database
$ids = @($pages.Rows | ForEach-Object { [int64]$_.p } | Where-Object { $_ -gt 16 } | Sort-Object)
"{0:N0} data pages chosen ({1}% of Documents and Transactions) in {2}" -f $ids.Count, $Percent, $mdf

Invoke-Sql "ALTER DATABASE $Database SET OFFLINE WITH ROLLBACK IMMEDIATE" | Out-Null
$t0 = Get-Date
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$body = New-Object byte[] (8192 - 96)
$fs = [IO.File]::Open($mdf, 'Open', 'ReadWrite', 'None')
try {
  foreach ($id in $ids) {
    $rng.GetBytes($body)
    [void]$fs.Seek($id * 8192 + 96, 'Begin')
    $fs.Write($body, 0, $body.Length)
  }
  $fs.Flush($true)
} finally { $fs.Close() }
"overwrote {0:N0} page bodies ({1:N0} MB) in {2:N0} s" -f $ids.Count, ($ids.Count * 8096 / 1MB), ((Get-Date) - $t0).TotalSeconds

Invoke-Sql "ALTER DATABASE $Database SET ONLINE" | Out-Null
Invoke-Sql "IF DATABASEPROPERTYEX(N'$Database', 'Updateability') = 'READ_WRITE' ALTER DATABASE $Database SET READ_ONLY WITH ROLLBACK IMMEDIATE" | Out-Null
$state = (Invoke-Sql "SELECT state_desc + ' ' + CASE is_read_only WHEN 1 THEN 'READ_ONLY' ELSE 'READ_WRITE' END AS s FROM sys.databases WHERE name = N'$Database'").Rows[0].s
"$Database is $state; queries that touch a damaged page now fail with error 824"
