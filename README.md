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

## Development

```bash
bundle config set --local path vendor/bundle
bundle install
bundle exec rake test
```
