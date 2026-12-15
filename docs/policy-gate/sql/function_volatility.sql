-- The volatility of a function the change request calls, for rule L-3: an
-- ADD COLUMN default that calls a volatile function rewrites the table (#51).
-- Usage:
--   psql -X -A -t -v schema=auth -v name=uid             -f function_volatility.sql
--   psql -X -A -t -v schema=''   -v name=gen_random_uuid -f function_volatility.sql
-- With a schema, only that schema. Without one, the schemas on the search
-- path, pg_catalog included, as Postgres resolves an unqualified call. We
-- cannot see the argument types, so with several overloads by that name we
-- report the most volatile. One row; volatility is null when no function by
-- that name is reachable.
SELECT CASE max(CASE p.provolatile WHEN 'i' THEN 1 WHEN 's' THEN 2 WHEN 'v' THEN 3 END)
         WHEN 1 THEN 'immutable' WHEN 2 THEN 'stable' WHEN 3 THEN 'volatile'
       END AS volatility
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE p.proname = :'name'
  AND CASE WHEN :'schema' = '' THEN n.oid = ANY (current_schemas(true)::regnamespace[])
           ELSE n.nspname = :'schema' END;
