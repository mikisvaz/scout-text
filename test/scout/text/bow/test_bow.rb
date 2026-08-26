# Adapted from rbbt-text 1.6.0: test/rbbt/bow/test_bow.rb (plan §D7: bow 5a).
# Swaps: requires -> scout, BagOfWords -> Scout::Text::BagOfWords.
require File.expand_path(__FILE__).sub(%r(/test/.*), '/test/test_helper.rb')
require File.expand_path(__FILE__).sub(%r(.*/test/), '').sub(/test_(.*)\.rb/,'\1')
require 'scout/text/bow/bow'

class TestBow < Test::Unit::TestCase

  def test_words
    assert_equal(["hello", "world"], "Hello World".words)
  end

  def test_terms
    text = "Hello World"

    assert_equal(["hello", "world"], Scout::Text::BagOfWords.terms(text,false).keys.sort)
    assert_equal(["hello", "hello world", "world"], Scout::Text::BagOfWords.terms(text,true).keys.sort)
  end

  def test_features
    text = "Hello world!"
    text += "Hello World Again!"

    assert_equal([2, 2], Scout::Text::BagOfWords.features(text, "Hello World".words.uniq.sort))
  end

  def test_stem
    assert_equal(["protein"], "Proteins".words)
  end
end


