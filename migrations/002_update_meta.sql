-- migrations/002_update_meta.sql
-- _sqlite_mcp_meta の description を改善（ソース分類・検索ガイダンス追加）

INSERT OR REPLACE INTO _sqlite_mcp_meta VALUES
  ('db',     'ruby_knowledge',
   'PicoRuby/CRuby/mruby/ruremaのナレッジ集約DB。trunk変更履歴・ドキュメントを蓄積。FTS5全文検索（trigram、3文字以上）とvec0ベクトル検索（768次元 ruri-v3）の両方が使える。semantic_searchはtrunk/article（AI生成変更記事）に最も効果的。ruremaドキュメントはFTS5のquery経由が正確。「Ruby」=CRuby、PicoRubyは明記すること'),
  ('table',  'memories',
   'Ruby関連ナレッジ本体。source値でコンテンツ種別を識別。trunk/article=AI生成日次変更記事（semantic_search向き）、trunk/diff=生git diff（FTS5向き、長文）、rurema/doctree=るりまドキュメント（ライブラリ・クラス単位で細分化）、docs/=gem RBS+README'),
  ('column', 'memories.source',
   'ソース識別子。分類: rurema/doctree:ruby4.0/{lib}=ライブラリ文書, rurema/doctree:ruby4.0/{lib}#{class}=クラス文書, ruby/ruby:trunk/article=CRuby日次変更記事, ruby/ruby:trunk/diff=CRuby生diff, picoruby/picoruby:trunk/article=PicoRuby変更記事, mruby/mruby:trunk/article=mruby変更記事, picoruby/picoruby:docs/{gem}=PicoRuby gem文書。ruremaは件数多いが細分化されている（LIKE "rurema%"で全件取得）'),
  ('column', 'memories.embedding',
   '未使用（常にNULL）。ベクトルデータはmemories_vecテーブルにのみ格納。semantic_searchはmemories_vecを使用'),
  ('table',  'memories_vec',
   '768次元ベクトル検索用（vec0仮想テーブル）。semantic_searchツールが内部使用。content+sourceプレフィックスで enriched embedding を格納。直接クエリせずchiebukuro_semantic_search_ruby_knowledgeツールを使うこと');
