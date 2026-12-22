use dbmovie;

-- quelques essais avec le user 'contrib' qui a accès à la vue 'movie_latest' en lecture et modif partielle

-- erreur
select * from movie;
select * from person;

-- OK
insert into movie_latest (title, year, duration) values ('The End of Oak Street', 2026, 99); -- id: 8080250
select * from movie_latest;
-- modif Dune 3 (id = 8079250)
select * from person where name = 'Denis Villeneuve'; -- id = 898288
update movie_latest set director_id = 898288 where id = 8079250;
update movie_latest set title = 'Dune partie 3' where id = 8079250; -- KO
select * from movie_latest;