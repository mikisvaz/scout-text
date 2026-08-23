# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_rner.rb tagger half (plan §D7, row 30).
# Integration layer, tagged :crfpp — the CRFPP::Tagger path needs the CRF++ ruby
# bindings; NERFeatures itself is covered by unit tests offline.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/ner/rner'

class TestRNERIntegration < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags * " "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end
  def test_crfpp_available_omits
    requires :crfpp
    begin
      require 'CRFPP'
    rescue LoadError, NameError
      omit "CRFPP ruby bindings not available"
    end
  end

  def test_tagger_extract
    requires :crfpp
    begin
      require 'CRFPP'
    rescue LoadError, NameError
      omit "CRFPP ruby bindings not available"
    end
    # Upstream trained a tiny inline model via NERFeatures#train on the BC2 model
    # directory (never shipped). Without a model file we cannot build a Tagger;
    # this test asserts the informative error path for a missing model.
    err = assert_raise(RuntimeError){ Scout::Text::NER.new(nil) }
    assert_include err.message, "model"
  end

end
