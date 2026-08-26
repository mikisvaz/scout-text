# Adapted from rbbt-text 1.6.0: test/rbbt/segment/test_annotation.rb (plan §D7).
# Requires -> scout; Document::Corpus.setup({}) needs the corpus W3 file, which
# is required by test_helper chain for document; here we require it directly.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/document'
require 'scout/text/document/corpus'
require 'scout/text/segment'
require 'scout/text/segment/annotation'

class TestAnnotation < Test::Unit::TestCase
  include Scout::Text

  def test_annotation
    text = "This is a document"
    Document.setup(text, "TEST", "test_doc1", nil)

    segment = Segment.setup("is", :offset => text.index("is"), :docid => text.docid)
    annotation = SegmentAnnotation.setup(segment, :type => :verb)

    assert_equal 'verb', annotation.annotid.split(":")[5]

    annotation = SegmentAnnotation.setup(segment.segid, :type => :verb)
    assert_equal 'verb', annotation.annotid.split(":")[5]
  end

  def test_annotid
    text = "This is a document"
    Document.setup(text, "TEST", "test_doc1", nil)

    corpus = Document::Corpus.setup({})

    corpus.add_document(text)

    segment = Segment.setup("is", :offset => text.index("is"), :docid => text.docid)
    annotation = SegmentAnnotation.setup(segment, :type => :verb)

    annotid = annotation.annotid(corpus)

    assert_equal 'verb', annotid.type
    assert_equal 'verb', annotid.annotation.type
    assert_equal 'is', annotid.annotation
  end
end
