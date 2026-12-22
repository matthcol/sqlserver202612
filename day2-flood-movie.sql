use dbmovie;
go

DECLARE @Iteration INT = 1;
WHILE @Iteration < 20000
BEGIN
	INSERT INTO movie (title, year) values (concat('Harry Potter ', @Iteration), 2030);
	SET @Iteration += 1;
END;
go
