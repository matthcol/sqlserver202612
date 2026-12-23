-- statistiques
use dbmovie;

DBCC show_statistics(movie, pk_movie);
DBCC show_statistics(person, idx_person_name);

select * from sys.stats 
where object_id = object_id('person');

select name, is_auto_create_stats_on, is_auto_update_stats_on, is_auto_update_stats_async_on
from sys.databases where name = 'dbmovie';

update statistics person(idx_person_name);
update statistics movie(idx_movie_director_id) with fullscan;
update statistics movie(idx_movie_director_id) with sample 25 percent;

DBCC show_statistics(movie, idx_movie_director_id);

-- all stats : apres restore, import db
EXEC sp_updatestats; 

-- => influer sur les plans d'execution / choix d'indexes