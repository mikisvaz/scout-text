# :network-tagged stub (plan §D7/W4): ensembl/organism variant of the finder
# seeds (Organism.lexicon, rbbt-sources). Filled in W8 with the pubmed/entrez
# adapter work; kept as a placeholder so the mapping is not lost.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestFinderIntegration < Test::Unit::TestCase
  def requires(*tags); omit "needs #{tags*" "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}; end

  def test_ensembl_organism_lexicon
    requires :network
    omit "W8: needs rbbt-sources Organism.lexicon + entrez seam (D4)"
  end
end
