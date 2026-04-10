require 'sqlite3'
require 'sqlite_vec'
require 'time'
require 'set'

module RubyKnowledgeStore
  class Migrator
    def initialize(db_path, migrations_dir:)
      @db_path        = db_path
      @migrations_dir = migrations_dir
    end

    def run
      db = SQLite3::Database.new(@db_path)
      db.enable_load_extension(true)
      SqliteVec.load(db)
      db.enable_load_extension(false)

      ensure_schema_migrations_table(db)
      applied = load_applied_migrations(db)

      sql_files = Dir[File.join(@migrations_dir, '*.sql')].sort
      sql_files.each do |path|
        filename = File.basename(path)
        next if applied.include?(filename)

        db.transaction do
          db.execute_batch(File.read(path))
          db.execute(
            'INSERT INTO _schema_migrations(filename, applied_at) VALUES (?, ?)',
            [filename, Time.now.utc.iso8601]
          )
        end
      end
    ensure
      db&.close
    end

    private

    def ensure_schema_migrations_table(db)
      db.execute_batch(<<~SQL)
        CREATE TABLE IF NOT EXISTS _schema_migrations (
          filename   TEXT PRIMARY KEY,
          applied_at TEXT NOT NULL
        );
      SQL
    end

    def load_applied_migrations(db)
      db.execute('SELECT filename FROM _schema_migrations').flatten.to_set
    end
  end
end
