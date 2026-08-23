# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_ngram_prefix_dictionary.rb (plan
# §D7: 5a, now 0 errors after B11 + the plain-Ruby replacement of the RubyInline
# helpers).
# Swaps: requires -> scout; NGramPrefixDictionary -> Scout::Text::NGramPrefixDictionary;
# TSV.open(file, :flat, :sep => ';') -> TSV.open(file, :type => :flat, :sep => ';')
# (scout TSV.open takes an option hash, not positional type).
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestNGramPrefixDictionary < Test::Unit::TestCase
  NGramPrefixDictionary = Scout::Text::NGramPrefixDictionary

  def test_match
    lexicon =<<-EOF
C1;aa;AA;bb b
C2;11;22;3 3;bb
    EOF

    TmpFile.with_file(lexicon) do |file|
      index = NGramPrefixDictionary.new(TSV.open(file, :type => :flat, :sep => ';'), "test")

      matches = index.match(' asdfa dsf asdf aa asdfasdf ')
      assert matches.select{|m| m.code.include? 'C1'}.any?
    end
  end

  def test_case_insensitive_match
    lexicon =<<-EOF
C1;aa
C2;bb
    EOF

    TmpFile.with_file(lexicon) do |file|
      index = NGramPrefixDictionary.new(TSV.open(file, :type => :flat, :sep => ';'), "test", true)

      matches = index.match('AA oo')
      assert matches.select{|m| m.code.include? 'C1'}.any?
      assert matches.include? 'AA'

      matches = index.match('AA')
      assert matches.select{|m| m.code.include? 'C1'}.any?
      assert matches.include? 'AA'

    end
  end

  def test_stream
    lexicon =<<-EOF
C1;aa;AA;bb b
C2;11;22;3 3;bb
    EOF

    TmpFile.with_file(lexicon.gsub(/;/,"\t")) do |file|
      index = NGramPrefixDictionary.new(file, "test")
      matches = index.match(' asdfa dsf asdf aa asdfasdf ')
      assert matches.select{|m| m.code.include? 'C1'}.any?
    end
  end

  # NEW (plan §D8 W4): the two RubyInline C helpers replaced by plain Ruby must
  # behave exactly like the C versions.
  def test_plain_ruby_stop_letter_helpers
    # space / newline / CR
    assert NGramPrefixDictionary.is_stop_letter(" ")
    assert NGramPrefixDictionary.is_stop_letter("\n")
    assert NGramPrefixDictionary.is_stop_letter("\r")
    # STOP_LETTERS chars
    NGramPrefixDictionary::STOP_LETTERS.each do |l|
      assert NGramPrefixDictionary.is_stop_letter(l), "expected #{l.inspect} to be a stop letter"
    end
    assert ! NGramPrefixDictionary.is_stop_letter("a")

    # fast_start_with: bytes at offset match cmp AND are followed by a stop letter
    # (or end of string)
    assert NGramPrefixDictionary.fast_start_with("aa bb", "aa", 0)
    assert NGramPrefixDictionary.fast_start_with("xx aa", "aa", 3)
    assert NGramPrefixDictionary.fast_start_with("aa", "aa", 0)
    # not at word end -> false
    assert ! NGramPrefixDictionary.fast_start_with("aabb", "aa", 0)
    # no byte match -> false
    assert ! NGramPrefixDictionary.fast_start_with("xx bb", "aa", 0)
  end
end
