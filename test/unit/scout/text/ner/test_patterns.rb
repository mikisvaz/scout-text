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

  def test_stem_branch_raises_when_stemmer_missing
    key = "NP[stem:gene]"
    proc = Scout::Text::PatternRelExt.transform_key(key)
    assert_kind_of Proc, proc
    chunk = nil
    if STEMMER_MISSING
      err = assert_raise(NotImplementedError){ proc.call(chunk) }
      assert_include err.message, 'stemmer'
    else
      # stemmer present: call succeeds (no raise) on a nil chunk is not possible;
      # build a minimal chunk and just assert no NotImplementedError surfaces.
      chunk = "the gene targets".split(" ").first
      def chunk.type; 'NP'; end
      def chunk.split(*a); ["gene"]; end
      assert_nothing_raised{ proc.call(chunk) }
    end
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
    # What we lock (real check, replacing an earlier tautological assert): the
    # TokenTrieNER carries the compiled chunk-Procs under the :PROCS key, and the
    # proc's binding references the pattern tokens (NP / with) via instance vars.
    assert_include pre.token_trie.index.keys, :PROCS
    procs = pre.token_trie.index[:PROCS]
    assert_equal 1, procs.length
    # The compiled :PROCS key tests chunk.type == "NP" AND a Gene-typed
    # NamedEntity among chunk.segments (pattern NP[entity:Gene]); the slack proc
    # skips type != "NP" tokens ("with" here). Fire it through match_chunks.
    # Chunk doubles must look like Segments to TokenTrieNER#make_match
    # (it reads t.offset / t.original): use Segments carrying `type` +
    # `segments` holding the NamedEntity (see make_match: it reads t.offset/t.original).
    gene = "BRAF".dup
    Scout::Text::NamedEntity.setup(gene, :type => "Gene", :code => nil)
    np   = "BRAF gene".dup;  Scout::Text::Segment.setup(np, 0)
    np2  = "BRAF gene".dup;  Scout::Text::Segment.setup(np2, 11)
    def np.type; "NP"; end
    def np.segments; @segments ||= []; end
    def np2.type; "NP"; end
    def np2.segments; @segments ||= []; end
    np.instance_variable_set(:@segments, [gene])
    np2.instance_variable_set(:@segments, [gene])
    m = pre.match_chunks([np, Scout::Text::Segment.setup("with", 9), np2])
    assert_equal 1, m.length, "NP-with-NP over Gene chunks must match once"
    assert_equal 0, m.first.offset, "match offset comes from the first chunk (np at 0)"
  end

end
