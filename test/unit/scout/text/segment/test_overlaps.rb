# Adapted from rbbt-text 1.6.0: test/rbbt/segment/test_overlaps.rb (plan §D7).
# Requires -> scout; upstream assertions kept verbatim (make_relative, range_in,
# includes); class name TestOverlaps preserved.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

require 'scout/text/segment'
require 'scout/text/segment/overlaps'

class TestOverlaps < Test::Unit::TestCase
  include Scout::Text

  def setup
    @text = <<-EOF
This is a first sentence. More recently, PPAR activators were shown to inhibit the activation of inflammatory response genes (such as IL-2, IL-6, IL-8, TNF alpha and metalloproteases) by negatively interfering with the NF-kappa B, STAT and AP-1 signalling pathways in cells of the vascular wall.
    EOF

    @entities = ["PPAR", "IL-2", "IL-6", "IL-8", "TNF", "TNF alpha", "NF-kappa B", "AP-1", "STAT"].collect do |literal|
      Segment.setup(literal, :offset => @text.index(literal))
    end

    @sentences = @text.partition(".").values_at(0, 2).collect do |sentence|
      Segment.setup sentence, :offset => @text.index(sentence)
    end
  end

  def test_make_relative
    sentence = @sentences[1]

    @entities.each do |e|
      assert_equal e, @text[e.range]
    end

    sentence.make_relative @entities do
      @entities.each do |e|
        assert_equal e, sentence[e.range]
      end

      @entities.each do |e|
        assert_not_equal e, @text[e.range]
      end
    end

    @entities.each do |e|
      assert_equal e, @text[e.range]
    end
  end

  def test_range_in
    sentence = @sentences[1]

    @entities.each do |e|
      assert_equal e.range_in(sentence).begin, sentence.index(e)
      assert_equal e.range.begin - sentence.offset, sentence.index(e)
    end
  end

  def test_includes
    sentence = @sentences[1]

    @entities.each do |e|
      assert sentence.includes?(e)
      assert ! e.includes?(sentence)
    end
  end

  def test_segment_offsets
    assert_equal @text.index("PPAR"), @entities[0].offset
    assert_equal 0, @sentences[0].offset
  end

  # LOCK-IN (plan W1): `alias end eend` keeps `end` callable on a Segment.
  def test_alias_end_callable
    a = Segment.setup("is", :offset => 2)
    assert_equal 3, a.eend
    assert_equal a.eend, a.end
  end

  # LOCK-IN: SegID mixes in SegmentRanges (range parsed from segid string) and
  # keeps the documented SegID#eend quirk (eend from segid STRING LENGTH).
  def test_segid_ranges_and_overlaps
    a = SegID.setup("TEST:1::abc:5..10")
    b = SegID.setup("TEST:1::abc:6..20")
    assert_equal 5..10, a.range
    assert a.overlaps?(b)
  end
end
