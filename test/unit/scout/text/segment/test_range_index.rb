# Adapted from rbbt-text 1.6.0: test/rbbt/segment/test_range_index.rb (plan §D7).
# B12 adaptation: scout-gear FixWidthTable keeps `FixWidthTable.get :memory, ...`
# (engine/persist shim) so the upstream call is used verbatim; file mode round-trips
# through Persist.persist with the fwt engine as upstream.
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
