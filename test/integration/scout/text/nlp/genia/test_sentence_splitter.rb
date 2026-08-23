# Adapted from rbbt-text 1.6.0: test/rbbt/nlp/genia/test_sentence_splitter.rb (plan §D7):
# :geniass-tagged. Real splits need the Geniass software installed.
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/genia/sentence_splitter'

class TestGeniaIntegration < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags * " "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end

  def test_return_features
    feats = Scout::Text::NLP.returnFeatures("MRG", ".", "IL-8")
    assert feats.include?("pw_mrg")
  end

  def test_process_labels
    requires :geniass
    # Availability probe (produce-free): omit unless Geniass software is installed.
    omit "Geniass not installed" unless Dir.exist?(File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Geniass'))
    text = "this is a sentence__0____ and this is another__1____ "
    labels = ["1\n", "0\n"]
    res = Scout::Text::NLP.process_labels(text, labels)
    assert res.include?("\n")
  end

  def test_geniass_sentence_splitter
    requires :geniass
    # Availability probe (produce-free): omit unless Geniass software is installed.
    omit "Geniass not installed" unless Dir.exist?(File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Geniass'))
    text = "This is a sentence. This is another one. This is a third one, and it is here."
    res = Scout::Text::NLP.geniass_sentence_splitter(text)
    assert res.length > 1
  end
end
