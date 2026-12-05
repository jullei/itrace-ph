-- iTracePH database - 01 Database creation
-- DBMS: PostgreSQL 16 (see README for why).
-- Run as a superuser or a role with CREATEDB:
--   psql -U postgres -f 01_create_database.sql

DROP DATABASE IF EXISTS itraceph;
CREATE DATABASE itraceph
    WITH ENCODING = 'UTF8'
         TEMPLATE = template0;

COMMENT ON DATABASE itraceph IS 'iTracePH: incident reporting, report tracking, review and verification, connection detection, and account management (NCR / Metro Manila demo).';

-- Connect to the new database before running the remaining scripts:
--   \c itraceph
