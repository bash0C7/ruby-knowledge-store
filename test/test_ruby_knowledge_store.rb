require_relative 'test_helper'
require 'tmpdir'
require 'tempfile'
require 'fileutils'

$LOAD_PATH.unshift File.join(__dir__, '..', 'lib')
require 'ruby_knowledge_store'

MIGRATIONS_DIR = RubyKnowledgeStore::MIGRATIONS_DIR

class TestRubyKnowledgeStore < Test::Unit::TestCase
  def setup
    @tmpdir  = Dir.mktmpdir('ruby_knowledge_store_test')
    @db_path = File.join(@tmpdir, 'test.db')

    migrator = RubyKnowledgeStore::Migrator.new(@db_path, migrations_dir: MIGRATIONS_DIR)
    migrator.run

    @store = RubyKnowledgeStore::Store.new(@db_path, embedder: StubEmbedder.new)
  end

  def teardown
    @store.close
    FileUtils.remove_entry(@tmpdir)
  end

  # 1. store() で1件挿入できること
  def test_store_returns_id
    id = @store.store('Hello PicoRuby', source: 'picoruby/picoruby:trunk')
    assert_not_nil id
    assert_kind_of Integer, id
    assert id > 0
  end

  # 2. 同一 content を2回 store しても重複しないこと（冪等性）
  def test_store_idempotent
    id1 = @store.store('Duplicate content', source: 'picoruby/picoruby:trunk')
    id2 = @store.store('Duplicate content', source: 'picoruby/picoruby:trunk')

    assert_not_nil id1
    assert_nil id2, 'duplicate store should return nil'

    stats = @store.stats
    assert_equal 1, stats[:total]
  end

  # 3. stats() でカウントが返ること
  def test_stats_returns_counts
    @store.store('Content A', source: 'picoruby/picoruby:trunk')
    @store.store('Content B', source: 'ruby/ruby:trunk')
    @store.store('Content C', source: 'picoruby/picoruby:trunk')

    stats = @store.stats
    assert_equal 3, stats[:total]
    assert_equal 2, stats[:by_source]['picoruby/picoruby:trunk']
    assert_equal 1, stats[:by_source]['ruby/ruby:trunk']
  end

  # 4. embedding 入力にソースプレフィックスが付与されること
  def test_embedding_text_has_source_prefix
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    store.store('GC改善の詳細', source: 'ruby/ruby:trunk/article')
    assert_match(/\ACRuby trunk 最新変更記事: /, embedder.last_input)
    store.close
  end

  # 5. rurema source のプレフィックスにクラス名が含まれること
  def test_embedding_text_rurema_class_prefix
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    store.store('文字列クラスの説明', source: 'rurema/doctree:ruby4.0/_builtin#String')
    assert_match(/Ruby 4\.0 String クラス/, embedder.last_input)
    store.close
  end

  # 6. rurema library source のプレフィックス
  def test_embedding_text_rurema_lib_prefix
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    store.store('YAML関連の説明', source: 'rurema/doctree:ruby4.0/yaml')
    assert_match(/Ruby 4\.0 yaml ライブラリ rurema ドキュメント: /, embedder.last_input)
    store.close
  end

  # 6b. ruby/ruby rdoc trunk のプレフィックスにクラス名と trunk が含まれること
  def test_embedding_text_ruby_rdoc_trunk_class_prefix
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    store.store('Box クラスの説明', source: 'ruby/ruby:rdoc/trunk/Ruby::Box')
    assert_match(/Ruby::Box/, embedder.last_input)
    assert_match(/trunk/, embedder.last_input)
    store.close
  end

  # 7. 長文は 2000 文字で truncate されること
  def test_embedding_text_truncated_for_long_content
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    long_content = 'x' * 5000
    store.store(long_content, source: 'ruby/ruby:trunk/diff')
    assert_operator embedder.last_input.length, :<=, 2000
    store.close
  end

  # 8. 超短文（10文字未満）は memories_vec に入らないこと
  def test_very_short_content_skips_vec
    embedder = StubEmbedder.new
    store = RubyKnowledgeStore::Store.new(@db_path, embedder: embedder)
    id = store.store('短文', source: 'rurema/doctree:ruby4.0/_builtin#X')
    assert_not_nil id

    require 'sqlite3'
    require 'sqlite_vec'
    db = SQLite3::Database.new(@db_path, readonly: true)
    db.enable_load_extension(true)
    SqliteVec.load(db)
    db.enable_load_extension(false)
    vec_count = db.get_first_value('SELECT count(*) FROM memories_vec WHERE memory_id = ?', [id])
    db.close

    assert_equal 0, vec_count, 'very short content should not be in memories_vec'
    assert_nil embedder.last_input, 'embedder should not be called for very short content'
    store.close
  end

  # 9. Migrator.run で memories テーブルが存在すること
  def test_migrator_creates_memories_table
    # setup で既に migrator.run 済み
    # 別の DB で再確認
    tmpdb = File.join(@tmpdir, 'migrator_test.db')
    migrator = RubyKnowledgeStore::Migrator.new(tmpdb, migrations_dir: MIGRATIONS_DIR)
    migrator.run

    require 'sqlite3'
    db = SQLite3::Database.new(tmpdb)
    db.results_as_hash = true
    tables = db.execute("SELECT name FROM sqlite_master WHERE type='table' AND name='memories'")
    db.close

    assert_equal 1, tables.size, 'memories table should exist after migration'
  end

  # 10. migration 003 で _sqlite_mcp_meta に hints_json/recipe_sql/recipe_label が追加されること
  def test_migration_003_extends_meta_columns
    tmpdb = File.join(@tmpdir, 'migrator_003.db')
    migrator = RubyKnowledgeStore::Migrator.new(tmpdb, migrations_dir: MIGRATIONS_DIR)
    migrator.run

    require 'sqlite3'
    db = SQLite3::Database.new(tmpdb)
    columns = db.execute('PRAGMA table_info(_sqlite_mcp_meta)').map { |row| row[1] }
    db.close

    assert_includes columns, 'hints_json'
    assert_includes columns, 'recipe_sql'
    assert_includes columns, 'recipe_label'
  end

  # 11. Migrator は複数回 run しても失敗しないこと
  def test_migrator_is_idempotent_across_runs
    tmpdir = Dir.mktmpdir
    db_path = File.join(tmpdir, 'idempotent.db')
    migrations_dir = File.expand_path('../migrations', __dir__)

    RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: migrations_dir).run
    # Second run must not raise — ALTER TABLE ADD COLUMN in 003 would fail
    # if the migrator re-ran it.
    RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: migrations_dir).run

    db = SQLite3::Database.new(db_path)
    rows = db.execute('SELECT filename FROM _schema_migrations ORDER BY filename')
    db.close
    filenames = rows.flatten
    assert_includes filenames, '001_schema.sql'
    assert_includes filenames, '002_update_meta.sql'
    assert_includes filenames, '003_extend_meta.sql'
  ensure
    FileUtils.remove_entry(tmpdir) if tmpdir
  end

  # 12. Migrator は適用済みマイグレーションを再実行しないこと
  def test_migrator_records_new_migrations_only
    tmpdir = Dir.mktmpdir
    db_path = File.join(tmpdir, 'new_only.db')
    migrations_dir = File.expand_path('../migrations', __dir__)

    # First run applies everything
    RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: migrations_dir).run

    db = SQLite3::Database.new(db_path)
    initial_ts = db.execute("SELECT applied_at FROM _schema_migrations WHERE filename = '001_schema.sql'").first.first
    db.close

    sleep 0.01 # ensure any re-apply would produce a different timestamp

    # Second run must skip already-applied migrations
    RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: migrations_dir).run

    db = SQLite3::Database.new(db_path)
    second_ts = db.execute("SELECT applied_at FROM _schema_migrations WHERE filename = '001_schema.sql'").first.first
    db.close

    assert_equal initial_ts, second_ts, 'already-applied migrations must not be rerun'
  ensure
    FileUtils.remove_entry(tmpdir) if tmpdir
  end

  def test_migrator_rolls_back_on_failure
    tmpdir = Dir.mktmpdir
    db_path = File.join(tmpdir, 'rollback.db')
    migrations_dir = File.join(tmpdir, 'migrations')
    FileUtils.mkdir_p(migrations_dir)

    # A valid migration followed by one that will fail partway through.
    File.write(File.join(migrations_dir, '001_init.sql'), <<~SQL)
      CREATE TABLE t (id INTEGER);
    SQL
    # The second file has a valid statement followed by a broken one.
    # execute_batch runs all statements; the second will raise.
    File.write(File.join(migrations_dir, '002_break.sql'), <<~SQL)
      CREATE TABLE ok_table (id INTEGER);
      INVALID SQL HERE;
    SQL

    migrator = RubyKnowledgeStore::Migrator.new(db_path, migrations_dir: migrations_dir)
    assert_raises(SQLite3::SQLException) { migrator.run }

    db = SQLite3::Database.new(db_path)
    # 001 should have been applied and recorded.
    recorded = db.execute("SELECT filename FROM _schema_migrations ORDER BY filename").flatten
    assert_equal ['001_init.sql'], recorded
    # ok_table must NOT exist — the 002 transaction was rolled back.
    ok_tables = db.execute("SELECT name FROM sqlite_master WHERE type='table' AND name='ok_table'")
    assert_empty ok_tables, 'transaction should have rolled back ok_table from 002'
    db.close
  ensure
    FileUtils.remove_entry(tmpdir) if tmpdir
  end
end
