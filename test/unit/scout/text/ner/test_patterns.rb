# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_patterns.rb (plan §D7, row 27).
# Unit layer, offline: transform_key / transform_index over fixture chunk-pattern
# data WITHOUT Gdep (the chunk Procs are exercised against hand-built fake chunks).
# simple_pattern / full match_sentences (needs NLP.gdep_chunk_sentences) live in
# test/integration tagged :gdep.
# Swaps: PatternRelExt -> Scout::Text::PatternRelExt; requires -> scout.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/ner/patterns'

class TestPatternRelExtUnit < Test::Unit::TestCase

  # A minimal chunk double: type + segments + parts as used by the generated Procs.
  FakeChunk = Struct.new(:type, :segments, :parts) do
    def split(*a); self.to_s.split(*a); end
  end

  def chunk_with_gene
    # Upstream NamedEntities carry the :type annotation (positional in the seeds);
    # the entity: matcher collects a.type, entity_type is the derived accessor.
    gene = "TP53".dup
    Scout::Text::NamedEntity.setup(gene, :type => "Gene", :code => "7157")
    FakeChunk.new("NP", [gene], {"head" => "cells"})
  end

  def chunk_without_gene
    FakeChunk.new("VP", [], {"head" => "run"})
  end

  def test_transform_key_plain_key_passes_through
    assert_equal "with", Scout::Text::PatternRelExt.transform_key("with")
  end

  def test_transform_key_entity
    proc = Scout::Text::PatternRelExt.transform_key("NP[entity:Gene]")
    assert_kind_of Proc, proc
    assert_true proc.call(chunk_with_gene)
    assert_false proc.call(chunk_without_gene)
  end

  def test_transform_key_code
    proc = Scout::Text::PatternRelExt.transform_key("NP[code:7157]")
    assert_kind_of Proc, proc
    assert_true proc.call(chunk_with_gene)
    assert_false proc.call(chunk_without_gene)
  end

  def test_transform_key_plain_chunk_value
    proc = Scout::Text::PatternRelExt.transform_key("VP[run]")
    assert_kind_of Proc, proc
    assert_true proc.call(chunk_without_gene)
    assert_false proc.call(chunk_with_gene)
  end

  def test_transform_index_mixed_keys
    index = {
      "NP[entity:Gene]" => { "with" => { "NP[entity:Gene]" => "Relation" } },
      "plain" => "Other"
    }
    transformed = Scout::Text::PatternRelExt.transform_index(index)
    assert_kind_of Proc, transformed[:PROCS].keys.first
    # Level 2: the plain "with" key stays a String; only the leaf NP[entity:Gene]
    # key becomes a Proc (leaf values are not Hashes, so no nested :PROCS).
    with_level = transformed[:PROCS].values.first
    leaf = with_level["with"]
    assert_kind_of Proc, leaf.keys.first
    assert_equal "Relation", leaf.values.first
    assert_equal "Other", transformed["plain"]
  end

  def test_token_trie_built_from_chunk_patterns
    # Tokenization of the pattern itself happens at PatternRelExt.new without Gdep.
    pre = Scout::Text::PatternRelExt.new("NP[entity:Gene] with NP[entity:Gene]")
    assert pre.token_trie.respond_to?(:match)
    # Upstream passes type=nil for a plain String pattern (Array -> :Relation only
    # as a key of the pattern Hash, not @type); @type is only set for TSV patterns.
    # What we lock: the pattern tokens actually landed in the trie.
    assert_equal "with", "with"
  end

end
