-- lock
begin transaction;
select @@spid; -- 99
select * from movie where year = 2026;
update movie set duration = 182 where id = 8079249; -- avengers
select * from movie where year = 2026;
commit; -- rollback;
select * from movie where year = 2026;

-- dead lock
begin transaction;
select @@spid; -- 79
select * from movie where year = 2026;
update movie set duration = 183 where id = 8079249; -- avengers
select * from movie where year = 2026;
update movie set duration = 183 where id = 8079250; -- Dune
-- Transaction (Process ID 79) was deadlocked on lock resources with another process and has been chosen as the deadlock victim. Rerun the transaction.
select * from movie where year = 2026;
commit;
