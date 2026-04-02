require_relative 'ruby_knowledge_store/embedder'
require_relative 'ruby_knowledge_store/migrator'
require_relative 'ruby_knowledge_store/store'

module RubyKnowledgeStore
  MIGRATIONS_DIR = File.expand_path('../migrations', __dir__)
end
