-- Extra checks run against every restored scratch DB. Must RAISE on failure.
DO $$
BEGIN
  IF (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE c.relkind = 'r' AND n.nspname NOT IN ('pg_catalog','information_schema')) = 0 THEN
    RAISE EXCEPTION 'No user tables found after restore';
  END IF;
END $$;
-- Example for a real app table (uncomment & edit):
-- DO $$ BEGIN IF (SELECT count(*) FROM public.orders) = 0 THEN RAISE EXCEPTION 'orders empty'; END IF; END $$;
