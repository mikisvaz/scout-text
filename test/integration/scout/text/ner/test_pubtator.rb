# W8 integration (:network + :gnormplus, plan rows 22/28): real Pubtator fetch
# and the real GNormPlus run. Availability probes keep this green-by-default.
# Adapted from test/rbbt/ner/test_pubtator.rb + test_g_norm_plus.rb.
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/ner/pubtator'
require 'scout/text/ner/g_norm_plus'

class TestPubtatorNetwork < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags*" "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end

  # D4 (W8 review): TAGS=all includes :network by definition. The extra probe
  # below omits (not errors) when the sandbox has no outbound connectivity, so
  # `TAGS=all rake test:all` stays green-by-default either way.
  def network_available?
    require 'socket'
    Timeout.timeout(3) do
      TCPSocket.new("www.ncbi.nlm.nih.gov", 443).close
    end
    true
  rescue StandardError
    false
  end

  def test_pubtator_real_fetch
    requires :network
    omit "no outbound network connectivity" unless network_available?
    corpus = Scout::Text::Document::Corpus.setup(Scout::Text.tmp["w8_corpus"])
    res = Scout::Text::Pubtator.pubtator_entities("11278441".split("|"))
    assert ! res.empty?
  end

  def test_gnormplus_real_run
    requires :gnormplus
    # exists?(produce: false): probing must NOT trigger the install claim
    # (upstream helper produces on exists?; the compile fails in this sandbox).
    omit "GNormPlus not installed" unless Scout::Text::GNormPlus::GNormPlus_software_path.exists?(produce: false)
    texts = ["ULK1 is regulated by mTOR", "HMGCR variants modify statin response"]
    mentions = Scout::Text::GNormPlus.process(texts)
    assert mentions.compact.any?{|m| m == "ULK1" }
  end
end
