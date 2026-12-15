-- Whether a type an ADD COLUMN uses is a constrained domain, for rule L-3:
-- adding a column of a domain with a CHECK or NOT NULL constraint, its own or
-- a base domain's, rewrites the table, because Postgres checks every row.
-- Usage:
--   psql -X -A -t -v schema=public -v name=nonempty_text -f type_domain.sql
--   psql -X -A -t -v schema=''     -v name=status        -f type_domain.sql
-- Without a schema, the type is resolved through the search path, as Postgres
-- resolves an unqualified type name. One row; constrained_domain is null when
-- the name is not a type (serial, for one).
WITH RECURSIVE chain AS (
  SELECT t.oid, t.typtype, t.typnotnull, t.typbasetype
  FROM pg_type t
  WHERE t.oid = to_regtype(CASE WHEN :'schema' = '' THEN quote_ident(:'name')
                                ELSE quote_ident(:'schema') || '.' || quote_ident(:'name') END)
  UNION ALL
  SELECT b.oid, b.typtype, b.typnotnull, b.typbasetype
  FROM pg_type b
  JOIN chain c ON b.oid = c.typbasetype
  WHERE c.typtype = 'd'
)
SELECT CASE WHEN count(*) = 0 THEN NULL
            ELSE coalesce(bool_or(typtype = 'd' AND (typnotnull OR EXISTS (
                   SELECT 1 FROM pg_constraint k WHERE k.contypid = chain.oid))), false)
       END AS constrained_domain
FROM chain;
