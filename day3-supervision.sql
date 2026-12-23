-- supervision

-- autres logs (GUI)
-- * journaux serveur (erreur) : error, error.1, error.2, ...
-- * journaux SQL Agent : sqlagent.out, sqlagent.1, sqlagent.2

-- niveau de log : SSMS -> server properties -> Security -> Login Auditing

-- rotation / retention : 
-- * qd: (re)d�marrage du service
-- * combien : current + 6

-- rotation manuelle
exec sp_cycle_errorlog;

use msdb;
exec sp_cycle_agent_errorlog;

-- + journaux windows

-- gestion des jobs (cf fichiers spécifiques pour leur definition)
-- visu resultat
-- dbcc sqlperf(logspace);
-- select * from sys.dm_db_log_info(db_id('dbmovie'));

-- types de jobs (sous syst�me)
-- * interne
--		* TSQL
--		* SSIS : execution package
-- * externe : user non sys-admin OS (d�faut user service agent, sinon mettre en place un proxy)
--		* PowerShell 
--      * CmdExec

-- historique : GUI ou SQL
select * from sysjobhistory;
select * from sysjobactivity;
select * from sysjobs;

exec sp_help_jobhistory;

-- activate /disable job
exec sp_update_job
	@job_name = N'DB Log Shrink',
	@enabled = 1
;
go

exec sp_update_job
	@job_name = N'DB Log Shrink',
	@enabled = 0
;
go

exec sp_help_job;

-- supervision des sessions et des transactions
select * from sys.server_principals; -- type : S (server SQL), G (group OS), U (user OS), R (role), C (certificat)  
select * from sys.sql_logins;  -- idem filtré sur le type S

use dbmovie;
select * from sys.database_principals;
select * from sys.database_principals where type = 'S';

create login umovie with password = 'P@ssw0rd';
create user umovie for login umovie;
select * from sys.database_principals where type = 'S';
alter role db_datareader add member umovie;
alter role db_datawriter add member umovie;

-- 2 sessions en umovie
-- sqlcmd -U umovie -d dbmovie -C
select user_name(), SUSER_SNAME();
go

-- supervision en tant que 'dbo' (depuis sa ou user domain)

-- qui ?
exec sp_who;
exec sp_who2;

exec sp_who 'umovie';  -- sessions: 51, 86

select * from sys.sysprocesses; -- who, program
select * from sys.sysprocesses where loginame in ('umovie', 'umoviereader');
kill 51;
exec sp_who 'umovie'; -- plus que 86
-- relance 2e connexion => spid 56

-- quoi ? maintenant
select * from sys.dm_exec_sessions where login_name = 'umovie';

-- query umovie
-- NB: si sqlcmd, pb de quoted identifier
-- set quoted_identifier on;  -- offpar defaut avec sqlcmd, on sur SSMS
-- go
with director_selection as (
	select *
	from person
	where name in (
		'Sam Raimi'
		, 'Clint Eastwood'
		, 'Martin Scorsese'
		, 'Quentin Tarantino'
		, 'Steven Spielberg'
		-- , 'Alfred Hitchcock'
		, 'Danny Boyle'
	)
)
select *
from person a
where not exists (
	select 1
	from director_selection d
	where not exists (
		select 1
		from 
			play pl
			join movie m on pl.movie_id = m.id
		where
			pl.actor_id = a.id
			and m.director_id = d.id
	)
);

select * from person where name in ('Sam Raimi', 'Clint Eastwood', 'Martin Scorsese', 'Quentin Tarantino');


-- retour à la supervision
select * from sys.dm_exec_sessions where login_name = 'umovie';
select * from sys.dm_exec_requests;

-- requetes actives
select * 
from 
	sys.dm_exec_sessions s
	join sys.dm_exec_requests r on s.session_id = r.session_id
	cross apply sys.dm_exec_sql_text(r.sql_handle) t
where login_name = 'umovie';

exec sp_who2 'umovie';
exec sp_who 'umovie';

-- top queries
select top 10 * 
from 
	sys.dm_exec_query_stats r
	cross apply sys.dm_exec_sql_text(r.sql_handle) t
order by r.total_worker_time desc;

-- 
exec sp_who 'umovie';
kill 57;
exec sp_who 'umovie';

-- sessions avec verrous
exec sp_who 'umovie';

-- session 1 : umovie (TODO)
-- session 2 : umovie (TODO)

-- supervision des verrous
select * from sys.dm_tran_locks
where 
	db_name(resource_database_id) = 'dbmovie'
	and request_session_id in (95, 99) -- TODO : join sur la table dm_exec_sessions
order by request_session_id
;

select * from sys.dm_tran_locks
where 
	db_name(resource_database_id) = 'dbmovie'
	and request_session_id in (
		select session_id from sys.dm_exec_sessions where login_name = 'umovie'
) 
order by request_session_id
;

DBCC useroptions; -- isolation level	read committed
select * from sys.databases; -- is_read_committed_snapshot_on = 0 <=> niveau isolation = read_committed sans snapshot

-- passer la base en read commited avec snapshot
alter database dbmovie set offline with rollback immediate;  
alter database dbmovie set read_committed_snapshot on;
select * from sys.databases;
alter database dbmovie set online;

-- en boucle surveiller les verrous pdt les transactions de umovie
select * from sys.dm_tran_locks
where 
	db_name(resource_database_id) = 'dbmovie'
	and request_session_id in (
		select session_id from sys.dm_exec_sessions where login_name = 'umovie'
) 
order by request_session_id
;

-- NB: DBCC (Database Console Commands) => admin TSQL
DBCC useroptions;
DBCC OPENTRAN; -- transactions actives
DBCC CHECKDB with no_infomsgs, all_errormsgs; -- intégrité physique (heure creuse)


		


