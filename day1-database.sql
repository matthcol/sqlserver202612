-- liste des bases
select * from sys.databases;
exec sp_databases;

CREATE DATABASE dbmovie; -- créée à partir de la base model
select * from sys.databases;

select @@version; 
-- Microsoft SQL Server 2025 (RTM-CU11-GDR) (KB5133577) - 17.0.5075.4 (X64)   Dec  2 2026 22:35:02   Copyright (C) 2025 Microsoft Corporation  Enterprise Developer Edition (64-bit) on Linux (Ubuntu 24.04.5 LTS) <X64>
 
SELECT SERVERPROPERTY('MachineName') AS ComputerName,
       SERVERPROPERTY('ServerName') AS InstanceName,
       SERVERPROPERTY('Edition') AS Edition,  -- Enterprise Developer Edition (64-bit)
       SERVERPROPERTY('ProductVersion') AS ProductVersion, -- version interne 16=2022, 17=2025
       SERVERPROPERTY('ProductLevel') AS ProductLevel,
	   SERVERPROPERTY('EngineEdition')  AS EngineEdition,
	   SERVERPROPERTY('Collation')  AS Collation
	   ;

select DB_NAME(); -- master

use dbmeteo;
select DB_NAME(); -- dbmeteo

create table ville(
	nom varchar(100)
);

-- identifiants insensibles à la casse et quotables
select * from ville;
select * from Ville;
select * from [ville];
select * from [Ville];
select * from [dbmeteo].[dbo].[ville]; -- nom complet <db>.<schema>.<table>
select * from dbmeteo.dbo.ville;

insert into ville (nom) values 
	('Tonneins'),
	('Pau'),
	('Nîmes'),
	('Niort'),
	('Nice'),
	('Arles'),
	('Zuydcoote'),
	('L''Haÿ-les-Roses')
;
insert into ville (nom) values 
	('bordeaux'),
	('paris')
;
select * from ville;
select * from ville order by nom; -- tri insensible à la casse (CI) et sensible aux accents (AS): SQL_Latin1_General_CP1_CI_AS ou French_CI_AS

select nom, upper([nom]) as [nom_maj] from ville order by [nom_maj];

select * from sys.databases;

select * from ville where nom = 'Bordeaux'; -- ok : bordeaux (CI)
select * from ville where nom = 'Nimes'; -- ko : Nîmes non trouvé (AS)
select * from ville where nom = 'nîmes'; -- OK

create database dbacteur collate French_CI_AS;
create database dbdicoes collate Modern_Spanish_CI_AS; 
select * from sys.fn_helpcollations() where name like 'french%';
select * from sys.fn_helpcollations() where name like '%spanish%';



use dbdicoes;
create table word(w varchar(50));
insert into word (w) values ('matador'), ('Mano'), ('mañana');
select * from word order by w;
select * from word where w = 'Mañana';

select * from sys.databases;
exec sp_databases;

drop database [dbvacances];
CREATE DATABASE [dbvacances]
 ON  PRIMARY 
( 
	NAME = N'dbvacances', 
	FILENAME = N'/data-mssql/dbvacances.mdf' , 
	SIZE = 32MB, 
	FILEGROWTH = 8MB
)
 LOG ON 
( 
	NAME = N'dbvacances_log', 
	FILENAME = N'/data-mssql/dbvacances_log.ldf' , 
	SIZE = 8MB, 
	FILEGROWTH = 8MB 
)
;

select * from sys.databases;
exec sp_databases;

-- dossiers : instance
select 
	SERVERPROPERTY('InstanceDefaultDataPath') as data_path,
	SERVERPROPERTY('InstanceDefaultLogPath') as log_path
;

-- dossiers : pour chaque base
select 
	database_id,
	db_name(database_id) as database_name,
	name,
	physical_name
from sys.master_files
order by database_id, name;
-- *.mdf : data (primaire)
-- *.ndf : data (secondaire si clusterisation)
-- *.ldf : logs
