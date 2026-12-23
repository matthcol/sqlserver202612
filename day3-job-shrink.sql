use msdb;
go

exec sp_add_job 
	@job_name = N'DB Log Shrink',
	@enabled = 1,
	@description = N'Shrink db log file',
	@owner_login_name = N'sa'  -- N'DOMAIN\mssql'
;
go

exec sp_add_jobstep
	@job_name = N'DB Log Shrink',
	@step_name = N'Shrink DB Log dbmovie',
	@subsystem = N'TSQL',
	@database_name = N'dbmovie',
	@command = N'dbcc shrinkfile(dbmovie_log)'
;
go

-- https://learn.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sp-add-schedule-transact-sql?view=sql-server-ver17
exec sp_add_schedule 
	@schedule_name = N'shrink_log_daily',
	@freq_type = 4,
	@freq_interval = 1,
	@freq_subday_type = 1,
	@active_start_date = 20261223,
	@active_start_time = 122000
;
go

exec sp_attach_schedule
	@job_name = N'DB Log Shrink',
	@schedule_name = N'shrink_log_daily'
;
go

exec sp_add_jobserver
	@job_name = N'DB Log Shrink',
	@server_name = N'(local)'
;
go


