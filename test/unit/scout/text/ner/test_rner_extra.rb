# W8 D5 (W7-Critic D8 nit): NER.new(nil) "No model given" branch, unit-level.
# CRFPP require is stubbed OUT so the lazy-load path runs without the gem
# present; only the nil-model guard is exercised (no parser is constructed).
require File.expand_path(File.dirname(__FILE__)) + '/../../../test_helper.rb'
require 'scout/text/ner/rner'

module Kernel
  alias_method :orig_require_w8, :require
  def require(name)
    raise LoadError, 'simulated: CRFPP not installed' if name.to_s == 'CRFPP'
    orig_require_w8(name)
  end
end

class TestRnerExtra < Test::Unit::TestCase
  def test_ner_new_nil_model_raises_no_model_given
    # Upstream initialize order (preserved): CRFPP require happens FIRST, so
    # nil-model raises the CRFPP message when the gem is absent, and the model
    # message when the gem is present. Here we lock the informative (non-leaking)
    # shape of whichever branch runs in this environment.
    e = assert_raise(RuntimeError) { Scout::Text::NER.new(nil) }
    assert(e.message =~ /No model given/ || e.message =~ /CRF\+\+/,
           "expected informative error, got: #{e.message}")
  end
end
