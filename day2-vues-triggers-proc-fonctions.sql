use dbmovie;
go

----------------------------------------------------------------------
-- VUES
----------------------------------------------------------------------

-- Films des annees 80
create or alter view movie_1980s as
select id, title, year, duration
from movie
where year between 1980 and 1989;
go
-- select * from movie_1980s;

-- Film + nom du realisateur (movie join person sur director_id)
create or alter view movie_director as
select
	m.id,
	m.title,
	m.year,
	m.duration,
	m.director_id,
	p.name as director_name
from movie m
left join person p on p.id = m.director_id; -- left join: certains films n'ont pas (encore) de realisateur connu
go
-- select * from movie_director;

-- Film + casting (movie - play - person)
create or alter view movie_casting as
select
	m.id,
	m.title,
	m.year,
	m.duration,
	p.name as actor_name,
	pl.character
from movie m
join play pl on pl.movie_id = m.id
join person p on p.id = pl.actor_id;
go
-- select * from movie_casting;

-- Films de l'annee courante et de l'annee precedente
create or alter view movie_latest as
select id, title, year, duration, director_id
from movie
where year in (year(getdate()), year(getdate()) - 1);
go
-- select * from movie_latest;


----------------------------------------------------------------------
-- AUDIT: table + un trigger par table
----------------------------------------------------------------------

drop table if exists audit_log;
create table audit_log (
	id integer identity primary key,
	audit_datetime datetime2 not null default sysdatetime(),
	login_name sysname not null default suser_sname(),
	table_name sysname not null,
	dml_action varchar(10) not null -- INSERT / UPDATE / DELETE
);
go

-- fonction utilitaire pour deduire l'action DML dans un trigger after insert/update/delete
create or alter function dml_action_from_inout(@has_inserted bit, @has_deleted bit)
returns varchar(10)
as
begin
	return case
		when @has_inserted = 1 and @has_deleted = 1 then 'UPDATE'
		when @has_inserted = 1 then 'INSERT'
		else 'DELETE'
	end;
end;
go

create or alter trigger trg_audit_person
on person
after insert, update, delete
as
begin
	set nocount on;
	insert into audit_log(table_name, dml_action)
	values (
		'person',
		dbo.dml_action_from_inout(
			cast(case when exists(select 1 from inserted) then 1 else 0 end as bit),
			cast(case when exists(select 1 from deleted) then 1 else 0 end as bit)
		)
	);
end;
go

create or alter trigger trg_audit_movie
on movie
after insert, update, delete
as
begin
	set nocount on;
	insert into audit_log(table_name, dml_action)
	values (
		'movie',
		dbo.dml_action_from_inout(
			cast(case when exists(select 1 from inserted) then 1 else 0 end as bit),
			cast(case when exists(select 1 from deleted) then 1 else 0 end as bit)
		)
	);
end;
go

create or alter trigger trg_audit_play
on play
after insert, update, delete
as
begin
	set nocount on;
	insert into audit_log(table_name, dml_action)
	values (
		'play',
		dbo.dml_action_from_inout(
			cast(case when exists(select 1 from inserted) then 1 else 0 end as bit),
			cast(case when exists(select 1 from deleted) then 1 else 0 end as bit)
		)
	);
end;
go

create or alter trigger trg_audit_have_genre
on have_genre
after insert, update, delete
as
begin
	set nocount on;
	insert into audit_log(table_name, dml_action)
	values (
		'have_genre',
		dbo.dml_action_from_inout(
			cast(case when exists(select 1 from inserted) then 1 else 0 end as bit),
			cast(case when exists(select 1 from deleted) then 1 else 0 end as bit)
		)
	);
end;
go

-- Test:
-- insert into person(name) values ('Test Person');
-- update person set name = 'Test Person 2' where name = 'Test Person';
-- delete from person where name = 'Test Person 2';
-- select * from audit_log order by id desc;


----------------------------------------------------------------------
-- PROCEDURE: ajout d'un film + realisateur (cree le realisateur si besoin)
----------------------------------------------------------------------

create or alter procedure add_movie_with_director
	@title varchar(300),
	@year smallint,
	@director_name varchar(150),
	@duration smallint = null
as
begin
	set nocount on;
	set xact_abort on;

	declare @director_id integer;
	declare @nb_homonymes integer;

	select @nb_homonymes = count(*), @director_id = max(id)
	from person
	where name = @director_name;

	if @nb_homonymes > 1
	begin
		throw 50001, 'Plusieurs personnes portent ce nom: impossible de determiner le realisateur sans ambiguite.', 1;
	end

	begin transaction;

	if @nb_homonymes = 0
	begin
		insert into person(name) values (@director_name);
		set @director_id = scope_identity();
	end

	insert into movie(title, year, duration, director_id)
	values (@title, @year, @duration, @director_id);

	commit transaction;
end;
go

-- Test:
-- exec add_movie_with_director @title = 'Dune: Part Three', @year = 2026, @director_name = 'Denis Villeneuve', @duration = 155;
-- exec add_movie_with_director @title = 'Un film avec homonyme', @year = 2026, @director_name = 'John Smith'; -- KO si plusieurs 'John Smith' en base


----------------------------------------------------------------------
-- PROCEDURE: ajout d'un film + son casting complet (atomique)
-- Ici, contrairement a add_movie_with_director, un insert partiel du
-- casting n'a pas de sens metier : soit le film est enregistre avec
-- tout son casting, soit rien n'est enregistre.
----------------------------------------------------------------------

-- type table pour passer la liste du casting en un seul appel
-- CREATE TYPE doit etre seule instruction du batch -> SQL dynamique pour le rendre idempotent
if type_id(N'dbo.casting_list_type') is null
begin
	exec(N'create type dbo.casting_list_type as table (
		actor_name varchar(150) not null,
		character varchar(100) null
	)');
end
go

create or alter procedure add_movie_with_casting
	@title varchar(300),
	@year smallint,
	@casting casting_list_type readonly,
	@duration smallint = null
as
begin
	set nocount on;
	set xact_abort on;

	-- detection des homonymes AVANT toute ecriture : on echoue "proprement"
	-- sans avoir touche la base si le casting est ambigu
	declare @nom_homonyme varchar(150);

	select top 1 @nom_homonyme = c.actor_name
	from @casting c
	join person p on p.name = c.actor_name
	group by c.actor_name
	having count(*) > 1;

	if @nom_homonyme is not null
	begin
		throw 50002, 'Acteur homonyme dans le casting: plusieurs personnes portent ce nom en base.', 1;
	end

	begin transaction;

	declare @movie_id integer;

	insert into movie(title, year, duration)
	values (@title, @year, @duration);

	set @movie_id = scope_identity();

	-- table de travail numerotee pour parcourir le casting ligne a ligne
	declare @casting_work table (rn int identity(1,1), actor_name varchar(150), character varchar(100));
	insert into @casting_work(actor_name, character)
	select actor_name, character from @casting;

	declare @rn int = 1, @nb int;
	declare @actor_name varchar(150), @character varchar(100), @actor_id integer;

	select @nb = count(*) from @casting_work;

	while @rn <= @nb
	begin
		select @actor_name = actor_name, @character = character
		from @casting_work where rn = @rn;

		select @actor_id = id from person where name = @actor_name;

		if @actor_id is null
		begin
			insert into person(name) values (@actor_name);
			set @actor_id = scope_identity();
		end

		insert into play(movie_id, actor_id, character)
		values (@movie_id, @actor_id, @character);

		set @actor_id = null;
		set @rn = @rn + 1;
	end

	commit transaction;
end;
go

-- Test:
-- declare @casting casting_list_type;
-- insert into @casting(actor_name, character) values
--     ('Timothee Chalamet', 'Paul Atreides'),
--     ('Zendaya', 'Chani');
-- exec add_movie_with_casting @title = 'Dune: Part Three', @year = 2026, @casting = @casting, @duration = 155;
--
-- select * from movie_casting where title = 'Dune: Part Three';
--
-- -- Cas d'echec (si 2 personnes nommees "John Smith" existent deja en base) :
-- -- rien n'est insere, ni le film, ni aucun acteur/role, meme les premiers de la liste.
-- declare @casting_ko casting_list_type;
-- insert into @casting_ko(actor_name, character) values ('John Smith', 'Role X');
-- exec add_movie_with_casting @title = 'Film KO', @year = 2026, @casting = @casting_ko;


----------------------------------------------------------------------
-- FONCTIONS
----------------------------------------------------------------------

-- Formatage d'une duree en minutes -> 'XhMM' (Ex: 125 -> '2h05')
create or alter function format_duration(@duration smallint)
returns varchar(10)
as
begin
	if @duration is null
		return null;

	declare @hours smallint = @duration / 60;
	declare @minutes smallint = @duration % 60;

	return cast(@hours as varchar(10)) + 'h' + right('0' + cast(@minutes as varchar(2)), 2);
end;
go
-- select dbo.format_duration(125); -- '2h05'
-- select dbo.format_duration(90);  -- '1h30'

-- Formatage 'titre (annee)' (Ex: 'The Terminator', 1984 -> 'The Terminator (1984)')
create or alter function title_year(@title varchar(300), @year smallint)
returns varchar(320)
as
begin
	return @title + ' (' + cast(@year as varchar(4)) + ')';
end;
go
-- select dbo.title_year('The Terminator', 1984); -- 'The Terminator (1984)'
