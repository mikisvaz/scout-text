# Adapted from rbbt-text 1.6.0: test/rbbt/test_document.rb (plan §D8 W3: 1a).
# Swaps: requires -> scout; Document -> Scout::Text::Document.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout-text'
require 'test/unit'

class TestDocument < Test::Unit::TestCase

  def test_docid
    text = "This is a document"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    assert_equal ["TEST", "test_doc1", nil, Misc.digest(text)] * ":", text.docid
  end

end
