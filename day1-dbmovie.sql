use master;

drop database dbmovie;
create database dbmovie collate Latin1_General_100_CI_AS; -- anglais avec qqs accents

exec sp_who2; -- connexions en cours

use dbmovie;
-- importer la base scripts 01 à 99

select count(*) from movie;

-- PK avec clause identity
-- https://learn.microsoft.com/fr-fr/sql/t-sql/statements/create-table-transact-sql-identity-property?view=sql-server-ver17
-- IDENTITY [ (seed , increment) ] 
-- * seed = valeur de départ
-- * increment = valeur ajoutée à chaque insert
-- activer ou desactiver (maintenance): SET IDENTITY_INSERT person ON|OFF;
select * from movie where year = 2026;
insert into movie (title, year) values ('Avengers: Doomsday', 2026);
select * from movie where year = 2026; -- new id: 8079249
insert into movie (title, year) values ('Dune: Part Three', 2026);
select * from movie where year = 2026; -- new id: 8079250

-- Cannot insert explicit value for identity column in table 'movie' when IDENTITY_INSERT is set to OFF.
insert into movie (id, title, year) values (1, 'Carmencita', 1894); -- KO

SET IDENTITY_INSERT movie on;
insert into movie (id, title, year) values (1, 'Carmencita', 1894); -- OK
select * from movie where year < 1900;
insert into movie (title, year) values ('The Odyssey', 2026); -- KO : pas d'id
SET IDENTITY_INSERT movie off;
insert into movie (title, year) values ('The Odyssey', 2026);
select * from movie where year = 2026;