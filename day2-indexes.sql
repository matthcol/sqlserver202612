use dbmovie;
go

----------------------------------------------------------------------
-- RAPPEL: index IMPLICITES deja en place (01-tables.sql)
----------------------------------------------------------------------
-- * PK => index CLUSTERISE unique automatique
--     person.id, movie.id, play(movie_id, actor_id)
-- * contrainte UNIQUE => index NON clusterise unique automatique
--     uniq_movie sur movie(title, year)
-- * have_genre n'a NI PK NI UNIQUE declare => AUCUN index implicite !
--     (et rien n'empeche une ligne (movie_id, genre) d'etre dupliquee)

select
	t.name as table_name,
	i.name as index_name,
	i.type_desc,
	i.is_unique,
	i.is_primary_key,
	i.is_unique_constraint
from sys.indexes i
join sys.tables t on t.object_id = i.object_id
where i.name is not null
order by t.name, i.index_id;
go


----------------------------------------------------------------------
-- INDEX SIMPLE NON CLUSTERISE sur une colonne de recherche frequente
----------------------------------------------------------------------
-- utile pour movie_1980s / movie_latest (predicat sur year)
drop index if exists idx_movie_year on movie;
create index idx_movie_year on movie(year);
go


----------------------------------------------------------------------
-- INDEX SUR CLES ETRANGERES NON COUVERTES PAR LA PK
----------------------------------------------------------------------
-- SQL Server ne cree PAS automatiquement d'index sur les colonnes de FK
-- (contrairement au comportement implicite d'autres SGBD).

-- movie.director_id : necessaire pour la jointure de movie_director
-- et pour "tous les films d'un realisateur donne"
drop index if exists idx_movie_director_id on movie;
create index idx_movie_director_id on movie(director_id);
go

-- play.actor_id : la PK (movie_id, actor_id) ne sert que si movie_id
-- est deja connu (ordre des colonnes). Pour le sens inverse,
-- "tous les films joues par un acteur", il faut un index dedie.
drop index if exists idx_play_actor_id on play;
create index idx_play_actor_id on play(actor_id);
go


----------------------------------------------------------------------
-- INDEX COMPOSITE (et sens inverse)
----------------------------------------------------------------------
-- have_genre n'a aucune contrainte : on en profite pour poser un index
-- UNIQUE composite qui fait aussi office de contrainte d'unicite
-- (empeche le doublon (movie_id, genre))
drop index if exists idx_have_genre_movie_genre on have_genre;
create unique index idx_have_genre_movie_genre on have_genre(movie_id, genre);
go

-- sens inverse : "tous les films d'un genre donne" (genre en tete)
drop index if exists idx_have_genre_genre_movie on have_genre;
create index idx_have_genre_genre_movie on have_genre(genre, movie_id);
go


----------------------------------------------------------------------
-- INDEX COUVRANT (colonnes INCLUDE)
----------------------------------------------------------------------
-- evite un "key lookup" vers la table movie pour les requetes qui
-- filtrent sur year et ne remontent que title/duration (movie_1980s,
-- movie_latest) : toutes les colonnes necessaires sont dans l'index
drop index if exists idx_movie_year_covering on movie;
create index idx_movie_year_covering
	on movie(year)
	include(title, duration);
go


----------------------------------------------------------------------
-- INDEX UNIQUE FILTRE
----------------------------------------------------------------------
-- poster_uri doit etre unique quand il est renseigne, mais la plupart
-- des films n'ont pas (encore) d'affiche (NULL). Un index FILTRE
-- n'indexe que les lignes concernees : plus leger qu'un index unique
-- classique (qui, lui, tolere aussi plusieurs NULL, mais indexe tout)
drop index if exists idx_movie_poster_uri_uniq on movie;
create unique index idx_movie_poster_uri_uniq
	on movie(poster_uri)
	where poster_uri is not null;
go


----------------------------------------------------------------------
-- INDEX SUR UNE COLONNE TEXTE DE RECHERCHE
----------------------------------------------------------------------
-- utilise par les recherches "where name = ..." dans add_movie_with_director
-- et add_movie_with_casting (day2-vues-triggers-proc-fonctions.sql)
drop index if exists idx_person_name on person;
create index idx_person_name on person(name);
go


----------------------------------------------------------------------
-- COLONNES CALCULEES ("virtuelles") + INDEX DESSUS
----------------------------------------------------------------------

-- 1) colonne calculee PERSISTEE : la valeur est stockee physiquement
--    dans la table (recalculee seulement a l'insert/update). Elle
--    s'indexe alors sans aucune restriction, comme une colonne normale.
if not exists (select 1 from sys.columns where object_id = object_id('movie') and name = 'decade')
begin
	alter table movie add decade as (year / 10 * 10) persisted;
end
go

drop index if exists idx_movie_decade on movie;
create index idx_movie_decade on movie(decade);
go

-- select decade, count(*) from movie group by decade order by decade;
-- select * from movie where decade = 1980; -- equivalent "indexe" de movie_1980s


-- 2) colonne calculee NON persistee : la valeur n'est pas stockee,
--    elle est recalculee a chaque lecture. On peut quand meme
--    l'indexer SI l'expression est DETERMINISTE et PRECISE (pas de
--    float, pas de fonction dependant de l'horloge/de l'etat serveur) :
--    SQL Server materialise alors la valeur uniquement dans les pages
--    de l'index, pas dans la table.
if not exists (select 1 from sys.columns where object_id = object_id('movie') and name = 'title_year_label')
begin
	alter table movie add title_year_label as (title + ' (' + convert(varchar(4), year) + ')');
end
go

drop index if exists idx_movie_title_year_label on movie;
create index idx_movie_title_year_label on movie(title_year_label);
go

-- select * from movie where title_year_label = dbo.title_year('The Terminator', 1984);


-- 3) CONTRE-EXEMPLE (volontairement commente) : une colonne calculee
--    NON deterministe ne peut ni etre persistee, ni etre indexee.
--    GETDATE() renvoie une valeur differente a chaque appel : elle est
--    non deterministe, donc interdite ici.
--
-- alter table movie add is_recent as
-- 	(case when year >= year(getdate()) - 1 then 1 else 0 end) persisted;
-- => Msg 4936: Computed column 'is_recent' in table 'movie' cannot be
--    persisted because the column is non-deterministic.
--
-- C'est pourquoi movie_latest reste une VUE calculee a la volee avec
-- GETDATE(), et s'appuie simplement sur idx_movie_year_covering plutot
-- que sur une colonne calculee indexee.


----------------------------------------------------------------------
-- RECAPITULATIF: tous les index du schema, colonnes cle + colonnes incluses
----------------------------------------------------------------------
select
	t.name as table_name,
	i.name as index_name,
	i.type_desc,
	i.is_unique,
	i.has_filter,
	i.filter_definition,
	string_agg(case when ic.is_included_column = 0 then c.name end, ', ')
		within group (order by ic.key_ordinal) as key_columns,
	string_agg(case when ic.is_included_column = 1 then c.name end, ', ') as included_columns
from sys.indexes i
join sys.tables t on t.object_id = i.object_id
join sys.index_columns ic on ic.object_id = i.object_id and ic.index_id = i.index_id
join sys.columns c on c.object_id = ic.object_id and c.column_id = ic.column_id
where i.name is not null
group by t.name, i.name, i.type_desc, i.is_unique, i.has_filter, i.filter_definition
order by t.name, i.name;
