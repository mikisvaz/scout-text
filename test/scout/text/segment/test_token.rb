# New lock-in test (plan D2 row 4 note; no upstream seed for Token.tokenize).
# Default split regex: `;` rides along with the preceding token (upstream quirk).
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/segment/token'

class TestToken < Test::Unit::TestCase
  include Scout::Text

  def test_tokenize_default_regex
    text = "The TP53 gene; and CDK5R1 protein."
    tokens = Token.tokenize(text)
    assert_kind_of Array, tokens
    # words are split on whitespace/punctuation, `;` rides along (upstream quirk)
    assert tokens.include?("TP53")
    assert tokens.any?{|t| t.include?("gene;")}, "expected a token carrying ';', got: #{tokens.inspect}"
    assert tokens.any?{|t| t.include?("CDK5R1")}
    # every token is annotated
    assert tokens.all?{|t| Token === t || t.annotation_types.include?(Token)}
  end

  def test_tokenize_offsets_are_aligned
    text = "alpha beta gamma"
    tokens = Token.tokenize(text)
    tokens.each do |t|
      assert_equal text[t.range], t, "#{t} offset #{t.offset} misaligned"
    end
  end
end
