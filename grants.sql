Do $$
Begin
    if not exists (
        select 1
        from pg_roles
        where rolname = 'inspector'
    ) then
        create role inspector
		with login password 'NetoSQL2025';
	else
		alter role inspector
		with login password 'NetoSQL2025';
    end if;
end
$$;

grant all privileges on schema fongelina_food to inspector;
grant all privileges on all tables in schema fongelina_food to inspector;

grant all privileges on all routines in schema fongelina_food to inspector;

grant usage on schema exts, information_schema, pg_catalog to inspector;

alter default privileges in schema fongelina_food 
grant all privileges on routines to inspector;

alter default privileges in schema fongelina_food 
grant all privileges on tables to inspector;


set role inspector;
select * from fongelina_food."order"; ---выполняется, радуемся
reset role;
