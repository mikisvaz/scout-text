# Adapted from rbbt-text 1.6.0: test/rbbt/document/corpus/test_pubmed.rb
# (plan row 15, §D7 mapping: file loads without rbbt-sources — claim
# unregistered; real fetch is :network integration).
require File.expand_path(File.dirname(__FILE__)) + '/../../../test_helper.rb'
require 'scout/text/document/corpus/pubmed'

class TestPubmedAdapter < Test::Unit::TestCase
  def test_module_loads_and_adds_corpus_methods
    # The adapter file loads and extends Document::Corpus with the PMID API
    # regardless of rbbt-sources availability (D4/U2).
    assert Scout::Text::Document::Corpus.instance_methods.include?(:add_pmid)
    assert Scout::Text::Document::Corpus.const_defined?(:PUBMED_NAMESPACE)
  end

  def test_claim_registered_only_when_rbbt_sources_present
    # With rbbt-sources installed in this env the PMID claim IS registered;
    # without it the rescue path leaves claims empty. Both are valid U2 states,
    # so assert the invariant: claim registration matches the gem's presence.
    begin
      require 'rbbt/sources/pubmed'
      present = true
    rescue LoadError
      present = false
    end
    keys = (Scout::Text::Document::Corpus.claims || {}).keys
    assert_equal present, keys.include?('PMID'),
                 "PMID claim registration must mirror rbbt-sources presence (found #{keys.inspect})"
  end
end
