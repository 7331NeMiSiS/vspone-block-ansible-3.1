# Run a .sql file against the local default SQL Server instance (Windows auth).
# Batches are split on lines that hold only "GO". Tokens such as __TARGET_GB__ are
# replaced from -Tokens before running. PRINT / RAISERROR(...,0,1) output is echoed.
param(
  [Parameter(Mandatory)] [string] $File,
  [hashtable] $Tokens = @{},
  [string] $Server = '.',
  # Report a failing batch and go on with the next (used by show-sample.sql, where
  # a damaged page is the point: error 824 is severity 24 and drops the connection).
  [switch] $ContinueOnError,
  # Run against another copy of the demo database (the air-gap demo uses its own name).
  [string] $Database = ''
)
$ErrorActionPreference = 'Stop'
$sql = Get-Content -Raw -Path $File
if ($Database) { $sql = $sql.Replace('NorthbridgeBank', $Database) }
foreach ($k in $Tokens.Keys) { $sql = $sql.Replace("__$($k)__", [string]$Tokens[$k]) }
$batches = [regex]::Split($sql, '(?im)^\s*GO\s*$') | Where-Object { $_.Trim() }

$cn = New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=master;Integrated Security=True;TrustServerCertificate=True;Application Name=cybersense-sql-demo"
$msgs = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
$cn.add_InfoMessage({ param($s, $e) [void]$msgs.Add(("[{0:HH:mm:ss}] {1}" -f (Get-Date), $e.Message)) })
$cn.Open()
$t0 = Get-Date
try {
  $i = 0
  foreach ($b in $batches) {
    $i++
    if ($cn.State -ne 'Open') { $cn.Open() }
    $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 0; $cmd.CommandText = $b
    try { [void]$cmd.ExecuteNonQuery() }
    catch {
      if (-not $ContinueOnError) { throw }
      $msgs | ForEach-Object { $_ }; $msgs.Clear()
      "ERROR: " + $_.Exception.InnerException.Message
      $cn.Close()
      continue
    }
    $msgs | ForEach-Object { $_ }; $msgs.Clear()
  }
} finally { $cn.Close() }
"{0}: {1} batches in {2:N0} s" -f (Split-Path $File -Leaf), $i, ((Get-Date) - $t0).TotalSeconds
