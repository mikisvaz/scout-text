# :network-tagged stub (plan §D7/W4): ensembl/organism variant of the finder
# seeds (Organism.lexicon, rbbt-sources). Filled in W8 with the pubmed/entrez
# adapter work; kept as a placeholder so the mapping is not lost.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/ner/rnorm'
require 'scout/text/ner/finder'

class TestFinderIntegration < Test::Unit::TestCase
  def requires(*tags); omit "needs #{tags*" "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}; end

  def test_ensembl_organism_lexicon
    requires :network
    omit "W8: needs rbbt-sources Organism.lexicon + entrez seam (D4)"
  end

  #--- W5: close the W4 d4 deferral ------------------------------------------
  # Finder::Instance's TSV branch needs Normalizer (rnorm, W5). Local fixture
  # lexicon; runs offline so it stays in this file but NOT behind a tag.
  def test_find_tsv_lexicon_normalizer_branch
    path = File.join(File.dirname(__FILE__), '../../../../fixtures/lexicons/genes.tsv')
    f = Scout::Text::Finder.new(path, :namespace => 'TESTGENE')
    assert_equal ['S000000029'], f.find('SYN1')

    f.add_instance(path, :namespace => 'TESTGENE')
    assert_equal 2, f.find('SYN1').length
  end
end
