# Adapted from rbbt-text 1.6.0: test/rbbt/test_segment.rb (plan §D7 seed mapping).
# Requires routed to scout; assertions kept verbatim (19a upstream count).
require File.expand_path('../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/document'
require 'scout/text/document/corpus'
require 'scout/text/segment'

class TestSegment < Test::Unit::TestCase
  include Scout::Text

  def test_segment
    text = "This is a document"
    Document.setup(text, "TEST", "test_doc1", nil)

    segment = Segment.setup("is", :offset => text.index("is"), :docid => text.docid)

    assert_equal text.docid + ":" + segment.offset.to_s + ".." + segment.eend.to_s,  segment.segid
  end

  def test_segid
    text = "This is a document"
    Document.setup(text, "TEST", "test_doc1", nil)

    corpus = Document::Corpus.setup({})

    corpus.add_document(text)

    segment = Segment.setup("is", :offset => text.index("is"), :docid => text.docid)

    segid = segment.segid(corpus)

    segment = segid.segment
    assert_equal "is", segment
  end

  def test_info
    segment = "test"
    segment.extend Segment
    segment.offset = 10
    # ScoutCoder: scout's annotation API exposes rbbt's `info` as
    # `annotation_info` (annotation_hash + annotation_types + annotated_array).
    assert segment.annotation_info.include? :offset
  end

  def test_eend_quirk
    # LOCK-IN (plan D2 row 1): SegID#eend uses the LENGTH OF THE SEGID STRING, not the
    # range end encoded in it. Upstream quirk preserved on purpose.
    segid = SegID.setup("TEST:1::abc:5..10")
    # eend = range.begin(5) + segid_string.length(17) - 1 = 21, NOT the encoded 10.
    assert_equal 21, segid.eend
    assert_equal 5..10, segid.range
  end

  def test_alias_end_callable
    # LOCK-IN (plan D2 row 1): `alias end eend` on Segment — needed by relocate etc.
    segment = Segment.setup("is", :offset => 2)
    assert_equal segment.eend, segment.end
    assert_equal 3, segment.end
  end

  def test_sort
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

    assert_equal [gene1,gene2], Segment.sort([gene2,gene1])

    assert_equal [gene1,gene2], Segment.sort([gene2.segid(corpus),gene1.segid(corpus)]).collect{|segid| segid.segment}
  end

  def test_clean_sort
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

    assert_equal [gene1,gene2], Segment.sort([gene2,gene1])

    assert_equal [gene3,gene2], Segment.clean_sort([gene2,gene1,gene3])
  end

  def test_split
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

    assert_equal ["This sentence mentions the ", gene3, " and the ", gene2, " protein"], Segment.split(text, [gene2, gene1, gene3])

    assert_equal ["This sentence mentions the ", gene3, " and the ", gene2, " protein"], Segment.split(text, [gene2, gene1, gene3].collect{|s| s.segid})
  end

  def test_align
    text =<<-EOF
Atypical teratoid/rhabdoid tumors (AT/RTs) are highly aggressive brain tumors of early childhood poorly responding to therapy.
    EOF

    parts = text.split(/\W/)
    Segment.align(text, parts)

    assert_equal "Atypical teratoid/".length, parts.select{|s| s == "rhabdoid"}.first.offset

    Document.setup(text, "TEST", "test_doc1", nil)

    parts = text.split(/\W/)
    Segment.align(text, parts)

    assert_equal parts.first.docid, text.docid
  end

  def test_align_parts
    text =<<-EOF
aabbccdd
    EOF

    parts = %w(aa bb cc dd)
    Segment.align(text, parts)

    parts.each do |p|
      assert_equal p, text[p.range]
    end
  end

  def test_relocate
    text = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    Document.setup(text, "TEST", "test_doc1", nil)

    gene1 = "TP53"
    gene1.extend Segment
    gene1.offset = text.index gene1
    gene1.docid = text.docid

    target = text.sub("This sentence", "Here is a sentence")

    Segment.relocate(gene1, text, target)

    assert_equal "TP53", target[gene1.range]
  end

  def test_index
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

    index = Segment.index([gene1, gene2, gene3], corpus)
    assert_equal "CDK5R1", index[gene2.offset + 1].segment.first

    TmpFile.with_file do |fwt|
      index = Segment.index([gene1, gene2, gene3], corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
      index = Segment.index([gene1, gene2, gene3], corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
    end

    index = Segment.index([gene1, gene2, gene3].collect{|s| s.segid}, corpus)
    assert_equal "CDK5R1", index[gene2.offset + 1].segment.first

    TmpFile.with_file do |fwt|
      index = Segment.index([gene1, gene2, gene3].collect{|s| s.segid}, corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
      index = Segment.index([gene1, gene2, gene3].collect{|s| s.segid}, corpus, fwt)
      assert_equal %w(CDK5R1), index[gene2.offset + 1].segment
    end
  end

end
