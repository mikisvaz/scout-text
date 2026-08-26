# Adapted from rbbt-text 1.6.0: test/rbbt/ner/rnorm/test_tokens.rb (plan §D7: 1a).
# Swaps: Tokenizer -> Scout::Text::Tokenizer; iii -> real assertions.
require File.expand_path(File.dirname(__FILE__)) + '/../../../../test_helper.rb'
require 'scout/text/ner/rnorm'

class TestRNormTokens < Test::Unit::TestCase
  def test_evaluate
    t = Scout::Text::Tokenizer.new
    assert t.evaluate("PDGFRA","PDGFRalpha") > 0
    # upstream `iii JUNB/JunB` (no assertions) -> real one:
    assert t.evaluate("JUNB","JunB") > 0
    assert_equal %w(PDGFR alpha), t.tokenize("PDGFRalpha")
  end
end
