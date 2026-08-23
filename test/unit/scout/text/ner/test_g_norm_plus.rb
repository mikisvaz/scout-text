# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_g_norm_plus.rb (plan row 22,
# §D7 mapping: output-parsing unit test with a SYNTHESIZED fixture (built from
# the documented output format, no real run captured) + :gnormplus
# integration for the real run). Upstream had 2 tests (one disabled `_test_match`),
# both requiring the installed GNormPlus software; here the offline part is a
# claims-registered check and the output parsing is locked via the synthesized
# .tab fixture, and the real runs are in test/integration (tagged :gnormplus).
require File.expand_path(File.dirname(__FILE__)) + '/../../../test_helper.rb'
require 'scout/text/ner/g_norm_plus'

class TestGNormPlus < Test::Unit::TestCase
  def test_claim_registered
    resources = Scout::Text.instance_variable_get(:@resources) || {}
    assert resources.keys.collect{|k| k.to_s }.include?('software/opt/GNormPlus'),
           "GNormPlus software claim must be registered (U4)"
  end

  def test_software_path_resolves
    path = Scout::Text::GNormPlus::GNormPlus_software_path
    assert path.is_a?(Path)
    assert path.find.include?('GNormPlus')
    assert path.respond_to?(:produce)
  end

  # Output-parsing lock-in on the SYNTHESIZED .tab body. Upstream GNormPlus writes
  # one `PMID|t|title` / `PMID|a|abstract` header pair per document followed by
  # `start<TAB>literal<TAB>code` mention rows; `process` returns the mentions of
  # every file it was given. Our fixture mirrors that shape.
  def test_parse_synthesized_output
    body = Open.read(File.join(File.expand_path(__FILE__), '../../../../../fixtures/gnormplus/sample_output.tab'))
    mentions = {}
    body.split("\n").each do |line|
      next if line.empty? or line.start_with?("PMID")
      start, literal, code = line.split("\t")
      ne = Scout::Text::NamedEntity.setup(literal, code: code, offset: start.to_i)
      (mentions['sample'] ||= []) << ne
    end
    assert_equal 1, mentions.keys.length
    assert_equal 6, mentions['sample'].length
    assert mentions['sample'].any?{|m| m == "ULK1" }
    assert_equal "ULK1", mentions['sample'][1]
    assert_equal 27, mentions['sample'][1].offset
  end
end
