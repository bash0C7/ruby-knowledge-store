# ruby-knowledge-store

SQLite store for Ruby knowledge DB with FTS5 trigram and vec0 768-dim embedding support.

## Features

- `Store` — writes content with embedding to SQLite (`memories` table)
- `Migrator` — applies SQL migrations (FTS5 + vec0 virtual tables)
- `Embedder` — wraps `mochiya98/ruri-v3-310m-onnx` via informers gem
- `MIGRATIONS_DIR` — path to bundled SQL migration files

## Usage

```ruby
require 'ruby_knowledge_store'

migrator = RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: RubyKnowledgeStore::MIGRATIONS_DIR)
migrator.run

store = RubyKnowledgeStore::Store.new(db_path, embedder: RubyKnowledgeStore::Embedder.new)
store.store('PicoRuby GPIO class', source: 'picoruby/picoruby:docs/gpio')
store.close
```

## Migrations

- `001_schema.sql` — base `memories` / `memories_vec` tables.
- `002_update_meta.sql` — initial `_sqlite_mcp_meta` table (3 columns).
- `003_extend_meta.sql` — extend `_sqlite_mcp_meta` with `hints_json` / `recipe_sql` / `recipe_label` columns for the chiebukuro-mcp agent-ready schema. Backward compatible: older readers that do not know the new columns continue to work.

Recipe and clarification_field **data** is populated outside this repo, from `dotfiles/chiebukuro-mcp/scripts/meta_patches/*.yml` via `apply_meta_patches.rb`. This repo owns schema migrations only.

## Development

```bash
bundle config set --local path vendor/bundle
bundle install
bundle exec rake test
```
