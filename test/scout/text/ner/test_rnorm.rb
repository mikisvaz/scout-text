# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_rnorm.rb (plan §D7: 10a target,
# 6 upstream tests kept + new lock-ins for the entrez seam and B10).
# Swaps: requires -> scout; Normalizer -> Scout::Text::Normalizer; Misc.* ->
# IndiferentHash.*.
require File.expand_path(File.dirname(__FILE__)) + '/../../../test_helper.rb'
require 'scout/text/ner/rnorm'

class TestRNORM < Test::Unit::TestCase

  def setup
    tmp = TmpFile.tmp_file("test-rnorm-")
    lexicon =<<-EOT
S000000029\tYAL031C\tGIP4\tFUN21
S000000030\tYAL032C\tPRP45\tFUN20
S000000031\tYAL033W\tPOP5\tFUN53
S000000374\tYBR170C\tNPL4\tHRD4
S000000375\tGENE1\tBBB\tCCC
S000000376\tAAA\tGENE1\tDDD
    EOT

    Open.write(tmp, lexicon)

    @norm = Scout::Text::Normalizer.new(tmp)
    FileUtils.rm tmp
  end

  def test_match
     assert_equal(["S000000029"], @norm.match("FUN21"))
     assert_equal(["S000000030", "S000000029", "S000000031"].sort, @norm.match("FUN").sort)
     assert_equal(["S000000030", "S000000029", "S000000031"].sort, @norm.match("FUN 2").sort)
     assert_equal(["S000000029"].sort, @norm.match("FUN 21").sort)
     assert_equal([], @norm.match("Non-sense"))
     assert_equal(["S000000029", "S000000374"], @norm.match("GER4"))
  end

  def test_select
    assert_equal(["S000000029"], @norm.select(["S000000030", "S000000029", "S000000031"],"FUN 21"))
  end

  def test_resolve
    assert_equal(["S000000029"], @norm.resolve("FUN 21"))
  end

  def test_order
    assert_equal(["S000000375"], @norm.resolve("GENE1"))
  end

  def test_token_evaluate
    assert @norm.token_evaluate("PDGFRA","PDGFRalpha") > 0
  end

  #--- Entrez seam (plan D4 / U2) ------------------------------------------------
  # Without a resolver: `select`/`resolve` must work and SKIP disambiguation
  # (entrez_score returns the candidates unchanged; Log.low path). No network,
  # no rbbt-sources required.
  def test_entrez_seam_without_resolver
    assert_nil Scout::Text::Entrez.resolver
    assert_equal(["S000000029"], @norm.resolve("FUN 21"))

    # ambiguous mention + text would normally go through entrez_score; with no
    # resolver it must fall back to the passed-in candidates (log-low skip).
    best_codes = [["S000000029", 100], ["S000000030", 100]]
    assert_equal best_codes, @norm.entrez_score(best_codes, "some text")
  end

  # With a FAKE resolver injected: the disambiguation path must actually run
  # (no network; the fake returns a known score mapping).
  def test_entrez_seam_with_fake_resolver
    fake = Object.new
    def fake.get_gene(genes)
      Hash[genes.collect{|g| [g, "GENE_TEXT_#{g}"]}]
    end
    def fake.gene_text_similarity(gene, text)
      text.include?("cellular") ? 100 : 1
    end

    Scout::Text::Entrez.resolver = fake
    begin
      assert_equal "GENE_TEXT_S000000029", Scout::Text::Entrez.get_gene(["S000000029"])["S000000029"]
      assert_equal 100, Scout::Text::Entrez.gene_text_similarity("g", "some cellular text")

      best_codes = [["S000000029", 100], ["S000000030", 100]]
      scores = @norm.entrez_score(best_codes, "growth signal")
      assert_equal [["S000000029", 1], ["S000000030", 1]], scores.sort
    ensure
      Scout::Text::Entrez.resolver = nil
    end
  end

  #--- B10: Hash branch must use the ARGUMENT ------------------------------------
  def test_to_entrez_hash_branch_uses_argument
    # Build a normalizer whose instance @to_entrez is nil; the entrez_score
    # Hash branch must still consult the to_entrez ARGUMENT (was @to_entrez).
    norm = @norm
    assert_nil norm.instance_variable_get(:@to_entrez)

    mapping = {"S000000029" => "840", "S000000030" => "8553"}

    fake = Object.new
    seen = []
    def fake.get_gene(genes); genes; end
    def fake.gene_text_similarity(gene, text); 50; end
    # capture which entrez ids were requested
    class << fake
      attr_accessor :requested
    end
    fake.requested = []
    fake.define_singleton_method(:get_gene) do |genes|
      fake.requested.concat(genes)
      Hash[genes.collect{|g| [g, g]}]
    end

    Scout::Text::Entrez.resolver = fake
    begin
      scores = norm.entrez_score([["S000000029", 100], ["S000000030", 100]], "text", mapping)
      # Both mapped entrez ids were requested (proving the ARGUMENT was used,
      # not the nil instance attribute).
      assert_equal %w(840 8553).sort, fake.requested.sort
      assert_equal [["S000000029", 50], ["S000000030", 50]], scores.sort
    ensure
      Scout::Text::Entrez.resolver = nil
    end
  end

  #--- Vendored SimpleDSL: both shipped configs load through it -------------------
  def test_configs_load_through_vendored_simple_dsl
    cue = Scout::Text::CueIndex.new(Scout::Text.share.rnorm["cue_default"].find)
    # CueIndex's `config` is the DSL-loaded config FILE path (a String), not a
    # rule list; the rules live in @rules (6 shipped rules: equal/standard/
    # cleaned/special/numbers/words).
    assert_kind_of String, cue.config
    assert_equal 6, cue.instance_variable_get(:@rules).length
    assert_equal [:equal, :standard, :cleaned, :special, :numbers, :words], cue.instance_variable_get(:@rules).collect{|r| r[0]}

    tok = Scout::Text::Tokenizer.new(Scout::Text.share.rnorm["tokens_default"].find)
    # Tokenizer#config stays nil (unlike CueIndex, whose @config is set by its
    # own `initialize`); the DSL evaluation evidence is @types/@order +
    # token_types itself.
    assert_nil tok.config
    assert tok.instance_variable_get(:@types).any?
    assert tok.instance_variable_get(:@order).any?
    assert tok.token_types("PDGFRalpha").any?
    assert_equal %w(PDGFR alpha), tok.tokenize("PDGFRalpha")
  end

  # W6 Critic D4 lock-in: resolver= accepts a BLOCK form and consumers dispatch to it.
  def test_resolver_block_form
    # scores: gene "1111" matches the text best
    # Mirror the object-resolver contract: get_gene(ids) -> {id => gene},
    # gene_text_similarity(gene, text) -> score. Here the block form must serve BOTH.
    # Block contract (documented in the resolver= comment): 1 arg => get_gene,
    # 2 args => gene_text_similarity. get_gene maps entrez-id -> gene object; the
    # similarity shape receives those gene objects.
    Scout::Text::Entrez.resolver do |*args|
      if args.length == 1
        Hash[args.first.collect{|g| [g, g]}]
      else
        (args.first == "1111") ? 90 : 10
      end
    end
    begin
      res = @norm.entrez_score([["S000000029", 100], ["S000000030", 100]], "some text",
                                {"S000000029" => "1111", "S000000030" => "2222"})
      # The block-form resolver served BOTH call shapes (get_gene -> identity Hash,
      # gene_text_similarity -> 90 for "1111", 10 otherwise), so entrez_score
      # returns the candidates with the resolver-derived scores attached.
      assert_equal [["S000000029", 90], ["S000000030", 10]], res
    ensure
      Scout::Text::Entrez.instance_variable_set(:@@resolver, nil) rescue nil
      Scout::Text::Entrez.class_eval { @@resolver = nil }
    end
  end

end
