use dbmovie;

-- Objets vues (logiques)
-- 1 vue = 1 query

select *
from movie_1980s
order by year desc, title
;

select *
from movie_director
where title like '%terminator%'
;

select *
from movie_latest
;

-- vue pour modification
create or alter view movie_latest as
select id, title, year, duration, director_id
from movie
where year in (year(getdate()), year(getdate()) - 1)
with check option -- verifie que le smodifs restent dans la vue
;

insert into movie_latest (title, year, duration, director_id) values ('Disclosure Day', 2026, 145, 229);

select *
from movie_latest
where title = 'Disclosure Day'
;

select *
from movie
where title = 'Disclosure Day'
;

-- errors avec la clause with CHECK Option
insert into movie_latest (title, year) values ('Old Movie', 1900);
update movie_latest set year = 2000 where id = 8080248;

create login contrib with password = 'P@ssw0rd';
create user contrib for login contrib;
grant select, insert on movie_latest to contrib;
grant update (duration, director_id) on movie_latest to contrib;
grant select on person to contrib;

-- Objets : code stocké
-- * types de données
-- * procédures
-- * fonctions
-- * triggers

-- check whoami
select USER_NAME(), SUSER_NAME(), SUSER_SNAME();

-- Exemple d'utilisation de fonction métier de la base
select 
	title,
	year,
	duration,
	dbo.title_year(title, year) as title_with_year,
	dbo.format_duration(duration) as duration_hm
from movie
where title like '%terminator%'
;

-- Exemple d'utilisation de procédure
exec add_movie_with_director @title = 'One Battle After Another', @year = 2025, @duration = 161, @director_name = 'Paul Thomas Anderson';

select * from movie_director where title like 'One Battle%';

exec add_movie_with_director @title = 'Blitz', @year = 2024, @duration = 120, @director_name = 'Steve McQueen';
-- Plusieurs personnes portent ce nom: impossible de determiner le realisateur sans ambiguite.

select * from person where name = 'Pierre Aknine'; -- 0 lignes
exec add_movie_with_director @title = 'Oradour, ne m''oublie pas', @year = 2026, @duration = 90, @director_name = 'Pierre Aknine';
select * from movie_director where title like 'Oradour%'; -- id : 8080252

-- Objets de type trigger
select * from audit_log;
select * from person where name like 'Matt Po%';
set dateformat ymd;
insert into person (name, birthdate) values ('Matt Pokora', '1985-09-26'); -- id: 11904874
select * from person where name like 'Matt Po%';
select * from person where birthdate = '1985-09-26';
set dateformat dmy;
select * from person where birthdate = '26/09/1985';
select * from audit_log; -- trace insert person
insert into play (movie_id, actor_id, character) values (8080252, 11904874, 'Philippe Gerbier');
select * from audit_log;

-- maintenance
alter table play disable trigger trg_audit_play;

delete from play; -- 66000 lignes
select * from audit_log; --rien de neuf
-- play script 04-data-play.sql
select * from audit_log; --rien de neuf

alter table play enable trigger trg_audit_play;

insert into play (movie_id, actor_id, character) values (8080252, 11904874, 'Philippe Gerbier');
select * from audit_log; -- OK

-- NB:
alter table play disable trigger all;
disable trigger all on database; -- base courante
disable trigger all on all server; -- tout le serveur
-- idem avec enable

-- Objets indexes
-- * avantage : accélerer les requetes (Ex: 1 million => 20)
-- * inconvénient : stockage
-- * implicite : clé primaire, contrainte unique
-- * explicite

-- avant index explicites
select * from person where name = 'Denis Villeneuve'; -- balaye toute la table
select * from person where id = 898288; -- recherche efficace dans l'index pk_person (implicite)

-- ajout indexes explicites : day2-indexes.sql
select * from person where name = 'Denis Villeneuve';
select * from person where name = 'Steve McQueen';

exec sp_spaceused 'movie'; 
-- name		rows	reserved	data	index_size	unused
-- movie	1195   	2888 KB		1216 KB	520 KB		1152 KB

select
    t.name                          as table_nom,
    i.name                          as index_nom,
    i.type_desc                    as type_index,
    p.rows                          as nb_lignes,
    sum(a.used_pages) * 8           as espace_utilise_ko,
    sum(a.data_pages) * 8           as donnees_ko,
    (sum(a.used_pages) - sum(a.data_pages)) * 8 as index_overhead_ko
from sys.tables t
join sys.indexes i    on t.object_id = i.object_id
join sys.partitions p on i.object_id = p.object_id and i.index_id = p.index_id
join sys.allocation_units a on p.partition_id = a.container_id
where t.name = 'movie'
group by t.name, i.name, i.type_desc, p.rows
order by espace_utilise_ko desc;
