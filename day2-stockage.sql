 -- fichiers data (.*.mdf) et log (*.ldf)
 -- * taille max .mdf 16 To
 -- * taille max .ldf 2 To
 use dbmovie;

 -- localisation du stockage
 select serverproperty('InstanceDefaultDataPath')    as data_path,
       serverproperty('InstanceDefaultLogPath')      as log_path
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



