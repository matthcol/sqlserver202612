use master;
select suser_sname(), user_name(), db_name();
-- umeteo	guest	master

use dbacteur; -- KO

use dbmeteo;
select suser_sname(), user_name(), db_name();
-- umeteo	umeteo	dbmeteo

-- illustre le role db_datareader (only)
select * from ville;
insert into ville(nom) values ('Toulouse'); -- KO
delete from ville; -- KO
update ville set nom = 'XYZ'; -- KO

-- illustre le role db_datawriter
insert into ville(nom) values ('Toulouse');
select * from ville where nom like 'Toulou%';
update ville set nom = 'XYZ' where nom like 'Toulou%';
select * from ville;
delete from ville  where nom like 'XYZ%';
select * from ville;

-- illustre le role db_ddladmin : DDL = Data Definition Language
-- KO sans le role
alter table ville add dept varchar(3);
create table meteo(
	nom_ville varchar(100),
	temperature decimal,
	precipitation decimal
);
drop table meteo;



select * from sys.tables;
select 
	role_principal_id, user_name(role_principal_id) as role_name, 
	member_principal_id, user_name(member_principal_id) as role_member
from sys.database_role_members;