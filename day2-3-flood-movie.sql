use dbmovie;
go

DECLARE @Iteration INT = 1;
WHILE @Iteration < 20000
BEGIN
	INSERT INTO movie (title, year) values (concat('Harry Potter ', @Iteration), 2030);
	SET @Iteration += 1;
END;
go

DECLARE @Iteration INT = 1;
WHILE @Iteration < 10
BEGIN
	INSERT INTO movie (title, year) values (concat('Rambo ', @Iteration), 2040);
	SET @Iteration += 1;
END;
go


DECLARE @Iteration INT = 1;
WHILE @Iteration < 1000
BEGIN
	INSERT INTO movie (title, year) values (concat('Fast and Furious ', @Iteration), 2050);
	SET @Iteration += 1;
END;
go

DECLARE @Iteration INT = 1;
WHILE @Iteration < 1000
BEGIN
	INSERT INTO movie (title, year) values (concat('Transformers ', @Iteration), 2060);
	SET @Iteration += 1;
END;
go

DECLARE @Iteration INT = 1;
WHILE @Iteration < 1000
BEGIN
	INSERT INTO movie (title, year) values (concat('Avatar ', @Iteration), 2070);
	SET @Iteration += 1;
END;
go


DECLARE @Iteration INT = 1;
WHILE @Iteration < 100000
BEGIN
	INSERT INTO movie (title, year) values (concat('Avengers ', @Iteration), 2070);
	SET @Iteration += 1;
END;
go

-- NB:
-- SELECT SESSIONPROPERTY('QUOTED_IDENTIFIER');
-- set quoted_identifier on;
