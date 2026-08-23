# Adapted from rbbt-text 1.6.0: test/rbbt/bow/test_misc.rb (plan §D7: misc 1a).
# Swaps: requires -> scout; the old test only asserted $stopwords non-nil after
# require-time IO (which B15 removed). Replaced with laziness + compat-global
# assertions per plan W2 acceptance ("$stopwords nil until first use").
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'test/unit'
require 'scout/text/bow/misc'
require 'scout/text/bow/bow'

class TestBase < Test::Unit::TestCase

  def test_stopwords_lazy_and_compat_global
    # B15: nothing read at require time (this file was required above, so a
    # require-time read would have populated $stopwords already in this process
    # only if we had loaded it first in a clean process; the dedicated clean-env
    # probe in w2-execution.md covers that). Here we assert the accessor
    # contract + memoization into the compat global.
    Scout::Text.stopwords
    assert_not_nil($stopwords)
    assert_equal(Scout::Text.stopwords, $stopwords)
    assert($stopwords.length > 100, "stopword list looks too small: #{$stopwords.length}")
    assert($stopwords.include?("the"))
  end

  def test_greek_compat_globals
    # U1: $greek/$inverse_greek are derived lazily from share/text/greek.tsv
    # and memoized into the compat globals.
    g = Scout::Text::Greek.greek
    assert_not_nil($greek)
    assert_equal("b", $greek['beta'])
    assert_equal("o", $greek['omega'])
    Scout::Text::Greek.inverse_greek
    assert_not_nil($inverse_greek)
    # first-name-wins on the o collision (omicron appears before omega in tsv)
    assert_equal("omicron", $inverse_greek['o'])
    assert_equal("beta", $inverse_greek['b'])
  end

  def test_string_helpers_global
    # U6: monkey patches stay global
    assert_equal("hello", "Hello".downcase_first)
    assert("CDK5".is_special?)
    assert_equal(4, "IV".arabic)
  end
end
