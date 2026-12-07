USE master;
IF DB_ID(N'WorkshopBackupDemo') IS NOT NULL
    THROW 50001, 'WorkshopBackupDemo already exists. Do not overwrite an existing database.', 1;

EXEC(N'CREATE DATABASE WorkshopBackupDemo;');
EXEC(N'ALTER DATABASE WorkshopBackupDemo SET RECOVERY FULL;');
EXEC(N'USE WorkshopBackupDemo;
CREATE TABLE dbo.RecoveryMarker
(
    MarkerId int NOT NULL CONSTRAINT PK_RecoveryMarker PRIMARY KEY,
    CreatedUtc datetime2(7) NOT NULL
        CONSTRAINT DF_RecoveryMarker_CreatedUtc DEFAULT SYSUTCDATETIME(),
    Note nvarchar(200) NOT NULL
);

INSERT dbo.RecoveryMarker (MarkerId, Note)
VALUES (1, N''Created before the first full backup'');

SELECT name, recovery_model_desc
FROM sys.databases
WHERE name = N''WorkshopBackupDemo'';

SELECT * FROM dbo.RecoveryMarker ORDER BY MarkerId;');
