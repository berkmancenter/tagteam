CREATE USER docker WITH ENCRYPTED PASSWORD 'docker';
-- The application role owns its databases: since PostgreSQL 15 a database-level
-- GRANT no longer lets a role create tables in the public schema.
CREATE DATABASE tagteam_development OWNER docker;
CREATE DATABASE tagteam_test OWNER docker;
