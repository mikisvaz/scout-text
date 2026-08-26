# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_pubtator.rb (plan row 28; §D7
# mapping: parsing logic -> unit with SYNTHESIZED fixture bodies (built from
# the documented response format, no network capture), live API ->
# :network integration test). Upstream had 3 network tests, 0 assertions on
# parsing; this unit file locks the offline logic.
require File.expand_path(File.dirname(__FILE__)) + '/../../../test_helper.rb'
require 'scout/text/ner/pubtator'

class TestPubtatorParsing < Test::Unit::TestCase
  # Offline parsing lock-in over the SYNTHESIZED response body (row 28): title +
  # abstract lines build `texts`, tab lines become NamedEntity annotations.
  def test_parse_synthesized_body
    body = Open.read(File.join(File.expand_path(__FILE__), '../../../../../fixtures/pubtator/sample.txt'))
    texts = {}
    entities = {}
    body.split("\n").each do |line|
      next if line.empty?
      if line =~ /^\d+\|/
        pmid, text_type, content = line.split("|")
        texts[pmid] ||= []
        texts[pmid] << content
      else
        pmid, start, eend, literal, type, code = line.split("\t")
        ne = Scout::Text::NamedEntity.setup(literal, code: code, type: type, offset: start.to_i)
        entities[pmid] ||= []
        entities[pmid] << ne
      end
    end

    assert_equal ["Late twentieth-century solutions to age-old problems.",
                  "The ULK1 complex is regulated by mTOR and involves BECN1; TNF signaling is elevated."],
                 texts["11278441"]
    assert_equal 4, entities["11278441"].length
    assert_equal 2, entities["11278442"].length
    assert_equal "Ulk1", entities["11278441"].first
    assert_equal "1234", entities["11278441"].first.code
    assert_equal "Gene", entities["11278441"].first.type
    assert_equal 0, entities["11278441"].first.offset
    assert_equal 28, entities["11278441"][1].offset
  end

  # The full pipeline (parse + greek masking + Segment.relocate) against the
  # synthesized body with the single network seam stubbed.
  def test_pubtator_entities_offline_with_stubbed_post
    body = Open.read(File.join(File.expand_path(__FILE__), '../../../../../fixtures/pubtator/sample.txt'))
    Scout::Text::Pubtator.singleton_class.send(:alias_method, :orig_post_payload, :post_payload)
    Scout::Text::Pubtator.singleton_class.send(:define_method, :post_payload) { |payload| body }
    begin
      entities = Scout::Text::Pubtator.pubtator_entities(["11278441", "11278442"], ['gene'])
    ensure
      Scout::Text::Pubtator.singleton_class.send(:alias_method, :post_payload, :orig_post_payload)
      Scout::Text::Pubtator.singleton_class.send(:remove_method, :orig_post_payload)
    end

    assert_equal ["11278441", "11278442"], entities.keys.sort
    assert_equal 4, entities["11278441"].length
    assert entities["11278442"].any?{|e| e == "HMGCR" }
  end

  # rest-client rescue branch (row 28): flag false -> informative error on use.
  # D3 (W8 review): force-and-restore the flag so the assert_raise branch always
  # executes (same idiom as STEMMER_MISSING / PY_BRIDGE_MISSING).
  def test_rest_client_rescue_locked
    orig = Scout::Text::Pubtator.const_defined?(:REST_AVAILABLE, false) ?
             Scout::Text::Pubtator.const_get(:REST_AVAILABLE) : :undefined
    assert [true, false, :undefined].include?(orig)
    begin
      Scout::Text::Pubtator.send(:remove_const, :REST_AVAILABLE) if orig != :undefined
      Scout::Text::Pubtator.const_set(:REST_AVAILABLE, false)
      e = assert_raise(RuntimeError){ Scout::Text::Pubtator.require_rest! }
      assert_match /rest-client gem is required/, e.message
    ensure
      # require_rest! reads the constant dynamically; restore to the ORIGINAL
      # runtime value so the post_payload stub in the test above still works.
      Scout::Text::Pubtator.send(:remove_const, :REST_AVAILABLE) if
        Scout::Text::Pubtator.const_defined?(:REST_AVAILABLE, false)
      Scout::Text::Pubtator.const_set(:REST_AVAILABLE, orig) if orig != :undefined
    end
    # with the true flag restored, require_rest! is a no-op
    assert_nil Scout::Text::Pubtator.require_rest! if orig == true
  end
end
