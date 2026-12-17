# CyberSense SQL demo: database corruption

A weekly, self-resetting demo of CyberSense finding a SQL Server database that was
destroyed in place by (simulated) ransomware.

| When (Europe/Amsterdam) | AAP job template | What happens |
|---|---|---|
| Friday 18:00 | CyberSense SQL - Reset | Drops `NorthbridgeBank`, generates a fresh one (about 12 GB of readable rows), clears the demo policy's alerts, scans: a **Clean** snapshot |
| Saturday 18:00 | CyberSense SQL - Corrupt | Garbles every readable value, damages 10% of the data pages in the database file, scans: a Critical **Database corruption** alert |
| Every day 07:00 | (CyberSense policy schedule) | Another scan, so the week shows a timeline of snapshots |

Snapshots are kept 7 days (Safe Snap, immutable) plus 1 day extended, so from
Saturday evening to the next Friday a presenter can show the last clean copy
(Friday) next to the corrupted ones.

## The pieces

| Piece | Where |
|---|---|
| SQL Server | VM `sqlcs01` (SQLCS01.kaname.lab) on the lab Hyper-V host; SQL Server 2022 Developer, default instance, Windows authentication |
| Database | `NorthbridgeBank` on `E:` = a VSP One B28 volume passed through to the VM (`E:\SQLData`, `E:\SQLLog`) |
| CyberSense policy | `SQL-Corrupt`: Block, CyberSense-managed snapshots, the volume as P-VOL, iSCSI to the CyberSense server |
| Playbooks | `sql_demo_reset.yml`, `sql_demo_corrupt.yml`, `tasks/cs_run_policy.yml` |
| SQL scripts | `files/new-database.sql`, `files/corrupt-database.sql`, `files/show-sample.sql`, run by `files/Invoke-SqlFile.ps1`; `files/Damage-DataPages.ps1` |

No credentials live in this folder. AAP supplies them: a Machine credential for the
Windows host (WinRM, NTLM) and a "CyberSense Credentials" credential, which injects
`cs_host`, `cs_user` and `cs_password`.

## The data

`NorthbridgeBank` belongs to "Northbridge Capital", the fictional bank of the lab
directory. Every value is random words from dictionaries inside `new-database.sql`.
Nothing is real.

| Table | Rows | Readable columns |
|---|---|---|
| `dbo.Customers` | 500,000 | name, e-mail, street, city, advisor note |
| `dbo.Accounts` | 750,000 | IBAN, type, currency, balance |
| `dbo.Transactions` | 5,000,000 | merchant, category, memo |
| `dbo.Documents` | about 1.4 million | title, a body of 20-30 sentences |
| `dbo.DemoStatus` | 1 per run | CLEAN or ENCRYPTED, with the time |

Set the size with `target_gb` (default 12; at least 10). Generation takes about
3 minutes.

## What the corruption does

Two stages, both in the Saturday job:

1. `corrupt-database.sql` rewrites each text value in place through SQL Server
   with `CRYPT_GEN_RANDOM` bytes of the same length, and creates
   `dbo.README_RESTORE_YOUR_DATA`, a ransom note that says plainly it is a
   CyberSense demonstration. Every name, memo and document now reads as garbled
   characters.
2. `Damage-DataPages.ps1` takes the database offline and overwrites the body of
   10% of the data pages of `Documents` and `Transactions` in the `.mdf` with
   random bytes, keeping each 96-byte page header, as file-level ransomware
   does. The database comes back online; a query that reaches a damaged page
   fails with error 824 ("incorrect checksum").

Stage 2 is what CyberSense detects. Tested on 2026-12-17 (CyberSense 9.1):

| Snapshot | After | CyberSense |
|---|---|---|
| 09:14 | fresh database | Clean |
| 09:28 | stage 1 only: every value garbled through SQL Server, pages still valid | **Clean**: no alert |
| 09:41 | stage 2: 154,481 page bodies (1.2 GB) overwritten | **Alert**: `Database corruption`, Critical, "DB corruption found in Snapshots." |

Both stages refuse to run unless the server's name is `sql_demo_computer_name`
(default SQLCS01), and touch only `NorthbridgeBank`. Before and after, the
database is CHECKPOINTed and set READ_ONLY, so the snapshot CyberSense takes
holds a consistent file (a snapshot of a database mid-write can raise a
corruption alert by itself).

## Showing it

In SSMS on `sqlcs01` (or any SQL client, Windows login):

```sql
USE NorthbridgeBank;
SELECT * FROM dbo.DemoStatus ORDER BY ChangedAt;
SELECT TOP 20 FirstName, LastName, Email, City FROM dbo.Customers;
SELECT TOP 20 TxnTime, Amount, Merchant, Memo FROM dbo.Transactions;  -- error 824 after Saturday
SELECT * FROM dbo.README_RESTORE_YOUR_DATA;   -- only after the Saturday job
```

`show-sample.sql` prints the same, and both jobs put its output in the job log.

## Running by hand

```bash
ansible-playbook sql_demo_reset.yml   -i inventory -e target_gb=12
ansible-playbook sql_demo_corrupt.yml -i inventory -e corrupt_percent=100 -e damage_percent=10
```

`corrupt_percent` (1-100) garbles that share of each table's rows;
`damage_percent` (1-100) damages that share of the big tables' data pages.
