# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_NER.rb (plan §D7: 1a).
# Swaps: requires -> scout; NER -> Scout::Text::NER.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestNER < Test::Unit::TestCase
  NER = Scout::Text::NER

  def test_true
    assert true
  end

  # NEW (plan §D8 W4): NER#entities dispatch — the Array and Segmented branches
  # live in the base class, so a minimal subclass must inherit them.
  def test_entities_dispatch
    stub = Class.new(NER) do
      def match(text, *args)
        [Scout::Text::NamedEntity.setup(text.dup, :entity_type => 'test')]
      end
    end

    assert_equal ['hello'], stub.new.entities('hello').collect{|m| m.to_s}

    doc = Scout::Text::Segmented.setup('hello world', [Scout::Text::Segment.setup('hello', 0)])
    # Segmented without protect falls through to match() on the whole string
    assert_equal 1, stub.new.entities(doc).length
    # with protect, only the unprotected remainder is processed (the segment
    # itself is protected away by split_segments(true))
    assert_equal 1, stub.new.entities(doc, true).length
    assert_equal ' world', stub.new.entities(doc, true).first.to_s
  end
end
