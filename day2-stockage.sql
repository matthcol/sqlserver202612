 -- fichiers data (.*.mdf) et log (*.ldf)
 -- * taille max .mdf 16 To
 -- * taille max .ldf 2 To
 use dbmovie;

 -- localisation du stockage
 select serverproperty('InstanceDefaultDataPath')    as data_path,
       serverproperty('InstanceDefaultLogPath')      as log_path,
	   serverproperty('InstanceDefaultBackupPath') as backup_path 
;

-- liste des fichiers
select * from  sys.master_files where name like 'dbmovie%';
select * from  sys.master_files where database_id = 6;
select * from  sys.master_files where db_name(database_id) = 'dbmovie';
-- NB : max_size = -1 = unlimited

-- filtré sur la base courante
select * from sys.database_files; -- NB : groupe de fichier => colonne data_space_id

-- groupes de fichiers
select * from sys.filegroups;

-- ajouter un fichier dans un groupe
alter database dbmovie add file (
	name = N'dbmovie2', filename = N'/var/opt/mssql/data/dbmovie2.mdf', size = 50MB, filegrowth = 10MB, maxsize = 1GB
) to filegroup [PRIMARY];

alter database dbmovie modify file (
		name = N'dbmovie', maxsize = 1GB
);

select
	case
		when max_size >=0 then cast(max_size as bigint) * 8 
		else NULL
	end as max_size_ko,
	df.* 
from sys.database_files df
order by data_space_id;

-- typologie de stockage differente (rapide SSD pour des tables temp, lent et pas cher pour des tables d'archives)
alter database dbmovie add filegroup ARCHIVE;
select * from sys.filegroups;

alter database dbmovie add file (
	name = N'dbmovie_archive01', filename = N'/var/opt/mssql/data/dbmoviearchive01.mdf', size = 50MB, filegrowth = 10MB, maxsize = 1GB
) to filegroup [ARCHIVE];

select
	case
		when max_size >=0 then cast(max_size as bigint) * 8 
		else NULL
	end as max_size_ko,
	filegroup_name(data_space_id) as filegroup,
	df.* 
from sys.database_files df
order by data_space_id;


create table movie_archive (
	id integer,
	title varchar(300) not null,
	year smallint not null,
	duration smallint null,
	synopsis text null,
	poster_uri varchar(300) null,
	color varchar(20) null,
	pg varchar(15) null,
	director_id integer null,
	constraint pk_movie_archive primary key(id)
) on [ARCHIVE]
;
select * from sys.tables;

select 
	t.name as table_nom, 
	s.name as schema_nom, 
	i.name as index_name,
	i.type_desc,
    filegroup_name(i.data_space_id) as filegroup_nom
from sys.tables t
join sys.schemas s on s.schema_id = t.schema_id
join sys.indexes i on i.object_id = t.object_id 
					and i.index_id in (0, 1)  -- limiter à lindex clustered (ou HEAP si absent)
;


exec sp_spaceused; --db
exec sp_spaceused 'movie'; -- table + tous ses ses indexes

-- fichiers de journalisations des transactions
-- niveau de récuperation (recovery model)
select 
	database_id, name,
	state, state_desc,
	recovery_model, 
	recovery_model_desc
from sys.databases;

select concat('/backup/dmovie_full_', format(getdate(), 'yyyyMMdd'), '.bak');

-- backup de la partie data + logs de la duree de sauvegarde
declare @backup_path nvarchar(255) = concat('/backup/dmovie_full_', format(getdate(), 'yyyyMMdd'), '.bak');
select @backup_path as backup_path;
backup database dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

-- backup (+ purge des logs)
declare @backup_path nvarchar(255) = concat('/backup/dmovie_log_', format(getdate(), 'yyyyMMdd'), '.bak');
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go


-- liste des backups
select *
from msdb.dbo.backupset
;

select * from sys.database_files; 

-- voir l'etat de reutilisation de fichier log : NOTHING, LOG_BACKUP
select 
	database_id, name,
	state, state_desc,
	recovery_model, recovery_model_desc,
	log_reuse_wait, log_reuse_wait_desc
from sys.databases;

-- voir le pourcentage d'utilisation des fichiers logs
dbcc sqlperf(logspace); -- retombé à 4%

-- ajout de données

dbcc sqlperf(logspace); -- log de 70MB => 135MB avec 60% occupé

-- status des VLF (Virtual Log Files) 
-- 1 VLF = 1 bloc de transaction avec un first_lsn, un last_lsn, un vlf_sequence_number
select * 
from sys.dm_db_log_info(db_id('dbmovie'))
-- where vlf_status = 2
; 
-- derniere ligne : seq 58, first LSN : 0000003A:00000010:0001

-- revoir l'etat de reuse : passé à LOG_BACKUP
select 
	database_id, name,
	state, state_desc,
	recovery_model, recovery_model_desc,
	log_reuse_wait, log_reuse_wait_desc
from sys.databases;

-- SSMS
-- * Base => propriétés => général => dernières dates backup data et backup log
-- * Base => (clic droit) taches => restaurer

-- ajouter 10 films Rambo
select top 1 [Current LSN] from sys.fn_dblog(null, null) order by [Current LSN] desc;
-- 0000003A:00005050:000A

select * 
from sys.dm_db_log_info(db_id('dbmovie'));
checkpoint; -- forcer une synchro des journaux dans un VLF du fichier LOG
select * 
from sys.dm_db_log_info(db_id('dbmovie'));

-- stats plus precises sur le VLF courant
select * 
from sys.dm_db_log_stats(db_id('dbmovie'));

-- backup journee suivante (simulée)
declare @backup_path nvarchar(255) = concat('/backup/dmovie_full_', format(getdate(), 'yyyyMMdd'), '_bis.bak');
select @backup_path as backup_path;
backup database dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

-- backup (+ purge des logs)
declare @backup_path nvarchar(255) = concat('/backup/dmovie_log_', format(getdate(), 'yyyyMMdd'), '_bis.bak');
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

dbcc sqlperf(logspace);
select * from sys.dm_db_log_info(db_id('dbmovie'));

-- récupérer de l'espace de logs
dbcc shrinkfile(dbmovie_log, 64);
dbcc sqlperf(logspace);

-- aussi possible sur un fichier de data si bcp de fragmentation
exec sp_spaceused; -- data prend 25MB
dbcc shrinkfile(dbmovie, 32); -- à chaud avec 1 peu de contention
exec sp_spaceused;

-- toute la base
dbcc shrinkdatabase(dbmovie, 10);  -- en pourcentage
exec sp_spaceused;

-- backup journee suivante (simulée)
declare @backup_path nvarchar(255) = concat('/backup/dmovie_full_', format(getdate(), 'yyyyMMdd'), '_ter.bak');
select @backup_path as backup_path;
backup database dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

-- backup (+ purge des logs)
declare @backup_path nvarchar(255) = concat('/backup/dmovie_log_', format(getdate(), 'yyyyMMdd'), '_ter.bak');
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

