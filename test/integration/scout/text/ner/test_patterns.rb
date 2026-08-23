# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_patterns.rb (plan §D7, row 27).
# Integration layer, tagged :gdep — the full match_sentences path needs
# NLP.gdep_chunk_sentences (Gdep software install). Omits without the tag AND
# without the Gdep software (availability probe).
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/ner/patterns'

class TestPatternRelExtIntegration < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags * " "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end
  def test_gdep_unavailable_omits
    requires :gdep
    # Availability probe (pulled forward from W9): omit unless Gdep is installed,
    # so a missing software dir produces an omission, not an error.
    # Availability probe WITHOUT triggering a produce: software paths only exist
    # after a successful install, so check for the directory without .find/.
    gdep_dir = File.join(ENV['HOME'], '.scout-text', 'software', 'opt', 'Gdep')
    omit "Gdep not installed" unless Dir.exist?(gdep_dir)
  end

  def test_chunk_pattern
    requires :gdep
    text = "Experiments have shown that TP53 found in cultivated cells interacts with CDK5 under certain conditions"

    gene1 = "TP53"
    Scout::Text::NamedEntity.setup(gene1, :offset => text.index(gene1), :entity_type => "Gene", :type => "Gene")

    gene2 = "CDK5"
    Scout::Text::NamedEntity.setup(gene2, :offset => text.index(gene2), :entity_type => "Gene", :type => "Gene")

    interaction = "interacts"
    Scout::Text::NamedEntity.setup(interaction, :offset => text.index(interaction), :entity_type => "Interaction", :type => "Interaction")

    Scout::Text::Segmented.setup(text, {:entities => [gene1, gene2, interaction]})

    pre = Scout::Text::PatternRelExt.new("NP[entity:Gene] VP[stem:interacts] with NP[entity:Gene]")
    omit "Gdep not installed" unless Dir.exist?(File.join(ENV["HOME"], ".scout-text", "software", "opt", "Gdep"))
    res = pre.match_sentences([text])

    assert_equal 1, res.length
    assert_equal "TP53 found in cultivated cells interacts with CDK5", res.first.first
  end

  def test_simple_pattern
    requires :gdep
    text = "Experiments have shown that TP53 interacts with CDK5 under certain conditions"
    gene1 = "TP53"
    Scout::Text::NamedEntity.setup(gene1, :offset => text.index(gene1), :entity_type => "Gene", :type => "Gene")
    gene2 = "CDK5"
    Scout::Text::NamedEntity.setup(gene2, :offset => text.index(gene2), :entity_type => "Gene", :type => "Gene")
    interaction = "interacts"
    Scout::Text::NamedEntity.setup(interaction, :offset => text.index(interaction), :entity_type => "Interaction", :type => "Interaction")
    Scout::Text::Segmented.setup(text, [gene1, gene2, interaction])

    omit "Gdep not installed" unless Dir.exist?(File.join(ENV["HOME"], ".scout-text", "software", "opt", "Gdep"))
    assert_equal "TP53 interacts with CDK5", Scout::Text::PatternRelExt.simple_pattern(text, "GENE INTERACTION with GENE").first
  end

end
