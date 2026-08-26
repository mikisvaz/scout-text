# Adapted from rbbt-text 1.6.0: test/rbbt/document/test_corpus.rb (plan §D8 W3: 3a).
# Swaps: requires -> scout; Document::Corpus -> Scout::Text::Document::Corpus.
#
# Lock-in coverage (plan §D8 W3):
# - corpus add/[] round-trip, hash-corpus (unit, pure Ruby) AND real
#   TokyoCabinet corpus (tokyocabinet gem IS installed here and loads fine in
#   the unit layer — kept in unit, untagged, per the W3 task note).
# - B2 multi-claim lock-in: two `claim`s registered on the SAME corpus; both
#   namespaces must resolve (upstream `claim` reset @claims, so the second
#   registration erased the first).
# - B14 TC round-trip: add_document through the real
#   `Persist.open_tokyocabinet` + `Scout::Text::Document::Corpus.setup` path,
#   retrieve by docid and by raw key, verify prefix lookup.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout-text'
require 'tokyocabinet'
require 'test/unit'

class TestDocumentCorpus < Test::Unit::TestCase

  def test_corpus
    text = "This is a document"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    corpus = Scout::Text::Document::Corpus.setup({})

    corpus.add_document(text)

    docid = text.docid(corpus)

    assert_equal docid.document, text
  end

  def test_find
    text = "This is a document"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    TmpFile.with_file do |path|
      corpus = Scout::Text::Document::Corpus.setup(path)

      corpus.add_document(text)

      assert corpus.docids("TEST:").map(&:to_s).include?(text.docid)

      # D1 (W3 Critic repair): dispatch a `:both` property through an ARRAY of
      # DocIDs — this is the array path that DOES work (DocID#document is
      # defined on the Entity, not through Document#define's instance_exec).
      docs = corpus.docids("TEST:")
      assert_equal 1, docs.document.length
      assert_equal text, docs.document.first.to_s
    end
  end

  def test_load
    text = "This is a document"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    TmpFile.with_file do |path|
      corpus = Scout::Text::Document::Corpus.setup(path)
      corpus.add_document(text)

      # B14 round-trip: reopen from disk and fetch by full docid key.
      reloaded = Scout::Text::Document::Corpus.setup(path)
      assert_equal text, reloaded[text.docid].to_s
    end
  end

  # B2 regression: upstream `claim` did `@claims = {}` on every call, so a
  # second registration erased the first. With the additive fix BOTH must work.
  def test_multiple_claims
    corpus = Scout::Text::Document::Corpus.setup({})

    Scout::Text::Document::Corpus.claim("TEST")  { |id, type| "Claimed TEST #{id} #{type}" }
    Scout::Text::Document::Corpus.claim("OTHER") { |id, type| "Claimed OTHER #{id} #{type}" }

    claims = Scout::Text::Document::Corpus.claims
    # NOTE: `claims` is a class-level registry (as upstream), so it may already
    # hold namespaces registered by earlier tests. Lock-in: BOTH new claims
    # coexist (upstream bug B2: the second `claim` erased the first).
    assert claims.keys.include?("TEST")
    assert claims.keys.include?("OTHER")
    assert_equal "Claimed TEST 42 TEXT", corpus["TEST:42:TEXT"]
    assert_equal "Claimed OTHER 7 TEXT", corpus["OTHER:7:TEXT"]
  end

  def test_claim_no_clobber_between_registrations
    # The B2 lock-in in its sharpest form: register A, then register B, then use
    # A again. Upstream this returned nil (claim A was gone).
    corpus = Scout::Text::Document::Corpus.setup({})
    Scout::Text::Document::Corpus.claim("A") { |id,| "a-#{id}" }
    Scout::Text::Document::Corpus.claim("B") { |id,| "b-#{id}" }
    assert_equal "a-1", corpus["A:1:TEXT"]
    assert_equal "b-2", corpus["B:2:TEXT"]
  end
end
