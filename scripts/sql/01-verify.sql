SELECT @@VERSION AS SqlVersion;

SELECT
    SERVERPROPERTY('InstanceDefaultDataPath') AS DefaultDataPath,
    SERVERPROPERTY('InstanceDefaultLogPath') AS DefaultLogPath;

SELECT DB_NAME(database_id) AS DatabaseName, type_desc, physical_name
FROM sys.master_files
ORDER BY database_id, file_id;

SELECT
    name,
    type_desc,
    physical_name,
    size * 8.0 / 1024 AS SizeMB,
    CASE WHEN is_percent_growth = 0 THEN growth * 8.0 / 1024 END AS GrowthMB,
    is_percent_growth
FROM tempdb.sys.database_files
ORDER BY file_id;

SELECT COUNT(*) AS TempdbDataFiles
FROM tempdb.sys.database_files
WHERE type_desc = 'ROWS';

SELECT name, value_in_use
FROM sys.configurations
WHERE name IN (
    'max degree of parallelism',
    'max server memory (MB)',
    'cost threshold for parallelism'
);

SELECT servicename, instant_file_initialization_enabled
FROM sys.dm_server_services;
