-- lock
begin transaction;
select @@spid; -- 95
select * from movie where year = 2026;
-- ....
select * from movie where year = 2026;
commit;


-- dead lock
begin transaction;
select @@spid; -- 87
select * from movie where year = 2026;
update movie set duration = 190 where id = 8079250; -- Dune
select * from movie where year = 2026;
update movie set duration = 190 where id = 8079249; -- Avengers : debloqué par la detection de deadlock
select * from movie where year = 2026;
commit;
