# NEW test (plan §D7 + §D8 W4): relationship html test. Upstream rbbt-text 1.6.0
# has NO test for lib/rbbt/relationship.rb anywhere in its suite (verified:
# grep -rn Relationship research/raw/test/ -> no hits), so the plan's "relationship
# html test" row is satisfied by this lock-in written from the source.
# NOTE: the html quirk is verbatim from upstream — heredoc keeps a literal
# backslash-newline inside the tag ("<span class='Relationship'\<newline>>"),
# i.e. the emitted span contains "\\\n" before ">". Pinned, not fixed.
require File.expand_path('../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestRelationship < Test::Unit::TestCase
  Relationship = Scout::Text::Relationship
  EXPECTED_HTML_PREFIX = "<span class='Relationship'\\\n>"

  def setup_pair
    a = Scout::Text::NamedEntity.setup('Nrl', :type => 'DBTF')
    b = Scout::Text::NamedEntity.setup('rhodopsin', :type => 'NONDBTF')
    Relationship.setup([a, b] * "~" + "#" + 'ACTIVATION', :terms => [a, b], :type => 'ACTIVATION')
  end

  def test_setup_and_text
    r = setup_pair

    assert_equal 'Nrl', r.terms.first
    assert_equal 'rhodopsin', r.terms.last
    assert_equal 'ACTIVATION', r.type
    assert_equal "ACTIVATION: Nrl, rhodopsin", r.text
  end

  def test_html
    r = setup_pair

    assert_equal EXPECTED_HTML_PREFIX + "ACTIVATION: Nrl, rhodopsin</span>", r.html
  end

  def test_segment_text
    seg = Scout::Text::Segment.setup('Nrl activates rhodopsin', 0)
    r = Relationship.setup('x', :segment => seg, :terms => [], :type => 'ACTIVATION')
    assert_equal 'Nrl activates rhodopsin', r.text
    assert_equal EXPECTED_HTML_PREFIX + "Nrl activates rhodopsin</span>", r.html
  end
end
