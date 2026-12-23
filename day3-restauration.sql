-- checkup after restore

-- script 99-checkup

-- recent data
select count(*) from movie where title like 'Harry Potter %' and year = 2030;
select count(*) from movie where title like 'Rambo %' and year = 2040;

-- ajout de 10000 Fast and Furious (script flood)

declare @backup_path nvarchar(255) = concat('/backup/dmovie_log_', format(getdate(), 'yyyyMMdd_HHmm'), '_ter.bak');
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

select * from sys.dm_db_log_info(db_id('dbmovie'));

-- ajout de 10000 Transformers (script flood)

declare @backup_path nvarchar(255) = concat('/backup/dmovie_log_', format(getdate(), 'yyyyMMdd_HHmm'), '_ter.bak');
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5;
go

select * from sys.dm_db_log_info(db_id('dbmovie'));

-- ajout de 10000 avatars (script flood)

-- crash avant la sauvegarde de logs

-- restoration avec dernier backup complet + sauvegardes logs
select count(*) from movie where title like 'Harry Potter %' and year = 2030;
select count(*) from movie where title like 'Rambo %' and year = 2040;
select count(*) from movie where title like 'Fast and Furious %' and year = 2050;
select count(*) from movie where title like 'Transformers %' and year = 2060;
select count(*) from movie where title like 'Avatar %' and year = 2070; -- perdus car apres la derniere sauvegarde de log

-- remettre les avatars

use master;
select name, state_desc from sys.databases where name = 'dbmovie';
alter database dbmovie set offline with rollback immediate;
select name, state_desc from sys.databases where name = 'dbmovie';


-- reperer le process qui essaie de fermer la base mais bloqué par des sessions actives (GUI)
select r.session_id, r.command, r.blocking_session_id, r.wait_type, s.login_name, s.host_name
from sys.dm_exec_requests r
join sys.dm_exec_sessions s on s.session_id = r.session_id
where r.command like 'ALTER%' or r.database_id = db_id('dbmovie');
kill 78;

-- base offline
-- fichiers data perdus mais pa le log courant

alter database dbmovie set online;
select name, state_desc from sys.databases where name = 'dbmovie'; -- RECOVERY_PENDING

-- backup le log courant pour le rajouter aux pieces de restauration
declare @backup_path nvarchar(255) = '/backup/dmovie_log_current.bak';
select @backup_path as backup_path;
backup log dbmovie
to disk = @backup_path
with compression, checksum, init, stats=5, no_truncate;
go

-- restauration avec backup complet + logs hourly + copy log courant
use dbmovie;
select count(*) from movie where title like 'Harry Potter %' and year = 2030;
select count(*) from movie where title like 'Rambo %' and year = 2040;
select count(*) from movie where title like 'Fast and Furious %' and year = 2050;
select count(*) from movie where title like 'Transformers %' and year = 2060;
select count(*) from movie where title like 'Avatar %' and year = 2070; -- all OK

-- restauration PITR = Point In Time Recovery
use master;

select backup_start_date, backup_finish_date, type, -- D=full, I=diff, L=log
       first_lsn, last_lsn, database_backup_lsn
from msdb.dbo.backupset
where database_name = 'dbmovie'
order by backup_start_date desc;

-- sequence de restauration fichier par fichier
restore database dbmovie from disk = '/backup/dmovie_full_20261222.bak' with norecovery, replace;
restore log dbmovie from disk = '/backup/dmovie_log_20261222.bak' with norecovery;
restore log dbmovie from disk = '/backup/dmovie_log_20261222_bis.bak' 
	with recovery, stopat = '2026-12-22 16:00:00';
select name, state_desc from sys.databases where name = 'dbmovie';

use dbmovie;
select count(*) from movie where title like 'Harry Potter %' and year = 2030;
select count(*) from movie where title like 'Rambo %' and year = 2040;  -- KO
select count(*) from movie where title like 'Fast and Furious %' and year = 2050;  -- KO
select count(*) from movie where title like 'Transformers %' and year = 2060;  -- KO
select count(*) from movie where title like 'Avatar %' and year = 2070;  -- KO

-- test de pieces de backup : GUI ou SQL
restore verifyonly from disk = '/backup/dmovie_full_20261222.bak';   -- fichier lisible, structure cohérente
restore verifyonly from disk = '/backup/dmovie_log_20261222.bak';
restore headeronly from disk = '/backup/dmovie_full_20261222.bak';   -- métadonnées : type, date, LSN, recovery model
restore headeronly from disk = '/backup/dmovie_log_20261222.bak';
restore filelistonly from disk = '/backup/dmovie_full_20261222.bak'; -- liste des fichiers logiques contenus
restore filelistonly from disk = '/backup/dmovie_log_20261222.bak';


