-- authentification mode (properties -> Security -> Server Authentication)
-- * WINDOWS (OS)
-- * SQL Server (interne par le serveur SQL)
-- * tiers (LDAP, ...)

select serverproperty('IsIntegratedSecurityOnly') as windows_only;
-- 1 : windows auth only
-- 0 : mixed (windows) or sql server only (linux)

-- users au niveau du serveur
select * from sys.server_principals;  -- Ex: name = sa (DBA), type = S, 0x01 (sid)
select sid, name, is_disabled, type, type_desc from sys.server_principals;
-- S : SQL_LOGIN (authent SQL Server)
-- G/U : G=Group, U=User, authent Windows (locale ou AD)
-- R : Role (pas de connexion)
-- C : Certificat

select sid, name, is_disabled, type, type_desc 
from sys.server_principals
where type in (
	'S',      -- SQL Server authent
	'G', 'U'  -- Windows Authent
);


alter login sa with password = 'P@ssw0rd';
alter login sa enable; -- ou disable

-- connexions CLI
-- sqlcmd -S localhost -U sa
-- sqlcmd -S localhost,1433 -U sa  # préciser le port
-- sqlcmd -S localhost -U sa -P 'mypassword' # avec mot de passe (!!sécurité)
-- sqlcmd -S localhost -U sa -C              # faire confiance au certificat (base dev) à partir version 18
select 
	SUSER_SNAME() as login,
	user_name() as user_db
; 

-- Doc: https://learn.microsoft.com/en-us/sql/relational-databases/security/authentication-access/create-a-database-user?view=sql-server-ver17

use master;
select * from sys.database_principals;

-- Authen SQL
create login umeteo with password = 'P@ssw0rd';
-- Authent Windows
create login [DOMAIN\matth] from windows;
create login [DOMAIN\gmsa_service123$] from windows;

select sid, name, is_disabled, type, type_desc 
from sys.server_principals
where type in (
	'S',      -- SQL Server authent
	'G', 'U'  -- Windows Authent
);

use dbmeteo;
create user umeteo for login umeteo;
create user matth for login [DOMAIN\matth];
select * from sys.database_principals;

-- joindre les 2 tables
select 
	sp.sid, sp.name as name_login, sp.type as type_login,
	dp.principal_id as user_id, dp.name as user_name, sp.type as user_type
from 
	sys.server_principals sp
	join sys.database_principals dp on sp.sid = dp.sid
where sp.type in ('S', 'G', 'U')
order by sp.sid;

-- privileges et roles
select * from sys.server_principals where type = 'R'; -- sysadmin, servadmin, dbcreator, diskadmin, ...
	-- GUI : Instance => Sécurité => role => membres
select * from sys.database_principals where type = 'R'; -- db_owner, db_ddladmin, db_datareader, db_datawriter
	-- GUI : Database => Sécurité => role => membres

-- SQL : membres role DB
select 
	role_principal_id, user_name(role_principal_id) as role_name, 
	member_principal_id, user_name(member_principal_id) as role_member
from sys.database_role_members;
-- 16384	db_owner	1	dbo
exec sp_helprolemember;
exec sp_helpuser;
exec sp_helpuser 'umeteo';


-- SQL : membres role Server
select 
	role_principal_id, suser_name(role_principal_id) as role_name, 
	member_principal_id, suser_name(member_principal_id) as role_member
from sys.server_role_members;
exec sp_helpsrvrolemember;

alter role db_datareader add member umeteo;
alter role db_datawriter add member umeteo;
alter role db_ddladmin add member umeteo;

-- NB: 
-- * db_owner (idem + gestion user + disque, ...)
-- * droit + fin 