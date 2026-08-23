# Adapted from rbbt-text 1.6.0: test/rbbt/nlp/test_nlp.rb (plan §D7): :gdep-tagged.
# Real Gdep parses need the Gdep software installed (Scout::Text.software.opt.Gdep).
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/nlp'

class TestNLPIntegration < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags * " "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end

  # Upstream seed: text = "This is a \nsentence. This is\nanother sentence. "
  def test_gdep_parse_sentences
    requires :gdep
    # Availability probe (produce-free): omit unless Gdep software is installed.
    omit "Gdep not installed" unless Dir.exist?(File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Gdep'))
    text = "This is a \nsentence. This is\nanother sentence. \n"
    res = Scout::Text::NLP.gdep_parse_sentences([text, text])
    res.zip([text, text]).each do |segment_list, sentence|
      segment_list.each do |segment|
        assert_equal sentence[segment.range], segment
      end
    end
  end

  def test_gdep_parse_sentences_extension
    requires :gdep
    # Availability probe (produce-free): omit unless Gdep software is installed.
    omit "Gdep not installed" unless Dir.exist?(File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Gdep'))
    text = "Atypical teratoid/rhabdoid tumors (AT/RTs)\nare highly aggressive brain\ntumors of early childhood poorly \nresponding to therapy.\n"
    res = Scout::Text::NLP.gdep_parse_sentences_extension([text, text])
    res.zip([text, text]).each do |segment_list, sentence|
      segment_list.each do |segment|
        assert_equal sentence[segment.range], segment
      end
    end
  end

  def test_gdep_chunks
    requires :gdep
    # Availability probe (produce-free): omit unless Gdep software is installed.
    omit "Gdep not installed" unless Dir.exist?(File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Gdep'))
    sentences = ["This is a sentence.", "This is another one."]
    res = Scout::Text::NLP.gdep_parse_sentences(sentences)
    chunks = Scout::Text::NLP.gdep_chunks(sentences.first, res.first)
    assert_equal 2, chunks.length
    assert_equal "B-NP", chunks.first.type
    assert chunks.first.parts.any?
  end
end
