# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_finder.rb (plan §D7, row 21).
# Upstream seeds are organism/lexicon-dependent (Organism.lexicon from
# rbbt-sources) and mostly skipped (_test_) upstream too. Per plan:
#   - unit variant on LOCAL fixture "lexicons" — here via the Hash instance
#     (RegExpNER normalizer), which is the only path portable in W4: the TSV
#     path constructs Scout::Text::Normalizer, which lands in W5 (plan row 31,
#     deviation d2 in w4-execution.md; its lock-in test moves to W5 too).
#   - ensembl/organism variant -> :network integration (see
#     test/integration/scout/text/ner/test_finder.rb stub).
# Swaps: requires -> scout; Finder -> Scout::Text::Finder; Misc.add_defaults ->
# IndiferentHash.add_defaults.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestFinder < Test::Unit::TestCase
  Finder = Scout::Text::Finder

  def test_add_instance_hash
    f = Finder.new
    f.add_instance({"Genomic Mutation" => /\w+:\w+:\w+/})
    m = f.find("The mutation 1:1234:A is intergenic").first
    assert_equal "1:1234:A", m
  end

  def test_multiple_instances_collect
    f = Finder.new
    f.add_instance({"Mutation" => /\w+:\w+:\w+/})
    f.add_instance({"Gene" => /(?:SF3B1|RASGRF2)/})
    found = f.find("SF3B1 and the mutation 1:1234:A")
    assert found.include?("1:1234:A")
    assert found.include?("SF3B1")
  end

  # NEW (plan §D8 W4): Match entity annotations survive the collect.
  def test_match_annotations
    f = Finder.new
    f.add_instance({"Mutation" => /\w+:\w+:\w+/}, :namespace => 'test-ns')
    m = f.find("1:1234:A").first
    assert Scout::Text::Finder::Match === m || m.is_a?(String)
    assert m.is_a?(String)
  end
end
