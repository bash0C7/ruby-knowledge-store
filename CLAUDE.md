# CLAUDE.md — ruby-knowledge-store

## 概要
SQLite + FTS5 trigram + vec0（768次元）による Ruby ナレッジ保存 gem。

## 主要クラス
- `RubyKnowledgeStore::Store` — `store(content, source:)` で保存、`stats` で統計
- `RubyKnowledgeStore::Migrator` — `run` で SQL マイグレーション適用
- `RubyKnowledgeStore::Embedder` — `embed(text)` で float 配列を返す（ONNX）
- `RubyKnowledgeStore::MIGRATIONS_DIR` — migrations/ への絶対パス定数

## テスト
- 実 ONNX モデルはテストで起動しない（StubEmbedder 使用）
- `bundle exec rake test`

## 依存
- sqlite3, sqlite-vec, informers（ONNX）
- Python 絶対禁止
