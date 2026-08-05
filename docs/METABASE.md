# Metabase integration

Create a dedicated read-only PostgreSQL login and expose only the marts schema. Run as a PostgreSQL administrator and replace the password securely.

```sql
create role metabase_reader login password 'replace_me';
grant connect on database labdb to metabase_reader;
grant usage on schema marts to metabase_reader;
grant select on all tables in schema marts to metabase_reader;
alter default privileges in schema marts grant select on tables to metabase_reader;
```

In Metabase, use host `postgres-lab`, port `5432`, database `labdb`, and the read-only role. Do not connect Metabase with the warehouse owner account.
