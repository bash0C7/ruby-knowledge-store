-- 003_extend_meta.sql
--
-- Extend _sqlite_mcp_meta to the chiebukuro-mcp agent-ready schema.
--
-- Added columns (all NULLABLE for backward compatibility):
--   hints_json   : structured hints for column / clarification_field rows (JSON TEXT)
--   recipe_sql   : SQL template body for recipe rows (SELECT / WITH only)
--   recipe_label : human-readable label for recipe rows
--
-- Existing rows are unaffected (ALTER TABLE ADD COLUMN). Older MetaReader
-- code paths that do not know about these columns continue to work because
-- the reader detects schema version via PRAGMA table_info and silently
-- returns empty results for missing columns.
--
-- After this migration, recipe and clarification_field data are populated
-- from dotfiles/chiebukuro-mcp/scripts/meta_patches/*.yml via
-- scripts/apply_meta_patches.rb. See CLAUDE.md in dotfiles for details.

ALTER TABLE _sqlite_mcp_meta ADD COLUMN hints_json   TEXT;
ALTER TABLE _sqlite_mcp_meta ADD COLUMN recipe_sql   TEXT;
ALTER TABLE _sqlite_mcp_meta ADD COLUMN recipe_label TEXT;
