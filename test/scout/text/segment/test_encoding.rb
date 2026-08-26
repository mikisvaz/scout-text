# Adapted from rbbt-text 1.6.0: test/rbbt/segment/test_encoding.rb (plan §D7).
# Assertions kept verbatim (2a upstream count).
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

require 'scout/text/segment'
require 'scout/text/segment/encoding'

class TestEncoding < Test::Unit::TestCase
  include Scout::Text

  def test_bad_chars
    text = "A funky character ™ in a sentence."

    assert_equal ["™"], Segment.bad_chars(text)
  end

  def test_ascii
    text = "A funky character ™ in a sentence."

    Segment.ascii(text) do
      assert_equal "A funky character ? in a sentence.",  text
    end

    Segment.ascii(text, "NONASCII") do
      assert_equal "A funky character NONASCII in a sentence.",  text
    end

    assert_equal "A funky character ™ in a sentence.",  text
  end
end
