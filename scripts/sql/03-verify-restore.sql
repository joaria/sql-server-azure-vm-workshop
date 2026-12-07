USE master;
IF DB_ID(N'WorkshopBackupDemo') IS NULL
    THROW 50002, 'The source demo database is missing.', 1;
IF DB_ID(N'WorkshopBackupDemo_Restored') IS NULL
    THROW 50003, 'The alternate-name restored database is missing.', 1;
SELECT N'Restored' AS Location, *
FROM WorkshopBackupDemo_Restored.dbo.RecoveryMarker
ORDER BY MarkerId;

IF NOT EXISTS (SELECT 1 FROM WorkshopBackupDemo_Restored.dbo.RecoveryMarker WHERE MarkerId = 1)
    THROW 50004, 'The pre-full-backup marker was not recovered.', 1;
IF NOT EXISTS (SELECT 1 FROM WorkshopBackupDemo_Restored.dbo.RecoveryMarker WHERE MarkerId = 2)
    THROW 50005, 'The post-full-backup marker was not recovered. Check PITR coverage and selected time.', 1;

SELECT N'Source' AS Location, *
FROM WorkshopBackupDemo.dbo.RecoveryMarker
ORDER BY MarkerId;

IF NOT EXISTS (SELECT 1 FROM WorkshopBackupDemo.dbo.RecoveryMarker WHERE MarkerId = 1)
    THROW 50006, 'The original source marker is missing.', 1;
IF EXISTS (SELECT 1 FROM WorkshopBackupDemo.dbo.RecoveryMarker WHERE MarkerId = 2)
    THROW 50007, 'The source still has marker 2. Complete the simulated deletion before verifying.', 1;

DBCC CHECKDB (N'WorkshopBackupDemo_Restored') WITH NO_INFOMSGS;
