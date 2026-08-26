# Adapted from rbbt-text 1.6.0: test/rbbt/segment/test_range_index.rb (plan §D7).
# B12 adaptation: the in-memory path keeps the upstream `FixWidthTable.get :memory,
# value_size, true` call verbatim (scout-gear still ships that class-method shim).
# The file-mode path does NOT go through `Persist.persist(..., :fwt, ...)` anymore:
# range_index.rb calls `FixWidthTable.get(persist_file, value_size, update)` directly
# and handles `write?`/`read` itself, because scout-gear registers the fwt engine
# differently (see range_index.rb header, research/w1-execution.md §4 d-B12).
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/document'
require 'scout/text/document/corpus'
require 'scout/text/segment'
require 'scout/text/segment/range_index'

class TestRangeIndex < Test::Unit::TestCase
  include Scout::Text

  def test_segment_index
    text = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    Document.setup(text, "TEST", "test_doc1", nil)

    corpus = Document::Corpus.setup({})

    corpus.add_document(text)

    gene1 = "TP53"
    gene1.extend Segment
    gene1.offset = text.index gene1
    gene1.docid = text.docid

    gene2 = "CDK5R1"
    gene2.extend Segment
    gene2.offset = text.index gene2
    gene2.docid = text.docid

    gene3 = "TP53 gene"
    gene3.extend Segment
    gene3.offset = text.index gene1
    gene3.docid = text.docid

    # in-memory mode (default persist_file == :memory)
    index = Segment::RangeIndex.index([gene1, gene2, gene3], corpus)
    assert_equal "CDK5R1", index[gene2.offset + 1].segment.first

    # file mode: build, query, reopen, query again (round trip)
    TmpFile.with_file do |fwt|
      index = Segment::RangeIndex.index([gene1, gene2, gene3], corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
      index = Segment::RangeIndex.index([gene1, gene2, gene3], corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
    end
  end
end
