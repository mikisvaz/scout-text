# Adapted from rbbt-text 1.6.0: test/rbbt/nlp/test_spaCy.rb (plan §D7): :python-tagged.
# Real parses need scout-rig (ScoutPython) AND the spacy python module + models.
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/spacy'

class TestSpaCyIntegration < Test::Unit::TestCase
  def requires(*tags)
    omit "needs #{tags * " "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}
  end

  def test_tokens
    requires :python
    # Availability probe: omit unless the spacy python module is importable.
    begin
      require 'scout/text/nlp/spacy'
      Scout::Text::SpaCy.require_python!
      PyCall.import_module('spacy')
    rescue StandardError, PyCall::Error => e
      omit "spacy python module not available (#{ e.class })"
    end
    tokens = Scout::Text::SpaCy.tokens("This is a sentence.")
    assert_equal 6, tokens.length
  end

  def test_segments_and_dep_graph
    requires :python
    # Availability probe: omit unless the spacy python module is importable.
    begin
      require 'scout/text/nlp/spacy'
      Scout::Text::SpaCy.require_python!
      PyCall.import_module('spacy')
    rescue StandardError, PyCall::Error => e
      omit "spacy python module not available (#{ e.class })"
    end
    text = "The fox sees the brown hen."
    tokens = Scout::Text::SpaCy.segments(text)
    assert tokens.length > 3
    graph = Scout::Text::SpaCy.dep_graph(text)
    assert_equal tokens.length, graph.keys.length
  end

  def test_paths
    requires :python
    # Availability probe: omit unless the spacy python module is importable.
    begin
      require 'scout/text/nlp/spacy'
      Scout::Text::SpaCy.require_python!
      PyCall.import_module('spacy')
    rescue StandardError, PyCall::Error => e
      omit "spacy python module not available (#{ e.class })"
    end
    text = "The fox sees the brown hen."
    tokens = Scout::Text::SpaCy.chunk_segments(text)
    path = Scout::Text::SpaCy.paths(text, tokens.first, tokens.last)
    assert path.length >= 2
  end
end
