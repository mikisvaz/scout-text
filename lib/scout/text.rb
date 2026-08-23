# scout-text main namespace and resource module (research/porting-plan.md D1).
#
# ScoutCoder: `Scout::Text` extends the global `Resource` module from
# scout-essentials and sets pkgdir 'scout-text'. Asset access MUST use brackets:
# `Scout::Text.share.text["greek.tsv"]` — dotted chains like `.share.text.greek.tsv`
# nest into directory trees (ecosystem §7 trap). See research/w0-resource-probe.md:
# repo-root `share/` IS on the pkgdir path maps (`current` map = {PWD}/{TOPLEVEL}/...),
# so share assets stay at the repo root, not under lib/share/.
module Scout
  module Text
    extend Resource
    self.pkgdir = 'scout-text'
  end
end

# --- Support (vendored, W0) -------------------------------------------------
require 'scout/text/support/simple_dsl'   # Scout::Text::SimpleDSL  (plan D3)
require 'scout/text/support/paths'        # Scout::Text::Paths      (plan D3b)

# --- Subsystems (waves W1-W8; requires land with each wave, plan D1/D8) -----
# W1 (landed): segment core. `scout/text/segment` pulls in document (DocID/Document,
# needed by SegID#docid) and the segment/* helpers via its own tail requires.
require 'scout/text/document'
require 'scout/text/document/corpus'
require 'scout/text/document/annotation'
require 'scout/text/relationship'
require 'scout/text/ner/NER'
require 'scout/text/ner/token_trieNER'
require 'scout/text/ner/ngram_prefix_dictionary'
require 'scout/text/ner/finder'
require 'scout/text/ner/brat'
require 'scout/text/segment'
require 'scout/text/segment/annotation'
require 'scout/text/segment/named_entity'
require 'scout/text/segment/token'
# W2 (landed): bow + greek + text/misc. bow/misc stays lazily loading its
# share assets (stopwords, greek.tsv) — nothing is read at require time (B15).
require 'scout/text/bow/misc'
require 'scout/text/bow/bow'
require 'scout/text/bow/dictionary'
require 'scout/text/text/misc'
# W3: require 'scout/text/document'
# W4 delivered (ner/NER, token_trieNER, ngram_prefix_dictionary, finder, brat, relationship live above).
require 'scout/text/ner/rnorm'
# W6: nlp chain (spacy.rb rescues LoadError for scout-rig internally, D3c).
# surface; but the plan D1 lists it in the chain, so it loads (python bridge optional).
require 'scout/text/nlp/nlp'
require 'scout/text/nlp/genia/sentence_splitter'
require 'scout/text/nlp/spacy'
# W7 (rows 27, 30): rner (CRFPP stays lazy inside NER#initialize) + patterns
# (stemmer optional; uses the live relationship + the fixed nlp).
require 'scout/text/ner/rner'
require 'scout/text/ner/patterns'
# W8 (rows 22, 28, 15): g_norm_plus (:gnormplus-tagged install claim, U4),
# pubtator (rest-client rescue-wrapped), pubmed (optional adapter: the file
# itself loads WITHOUT rbbt-sources and only registers the PMID claim when the
# rescue succeeds — D4/U2, see the file header).
require 'scout/text/ner/g_norm_plus'
require 'scout/text/ner/pubtator'
require 'scout/text/document/corpus/pubmed'
# OPT-IN entrez adapter (plan D4 / adopted U2). NOT loaded by the main chain:
# users `require 'scout/text/ner/rnorm/entrez'` explicitly to register an
# entrez resolver backed by rbbt-sources. Core stays rbbt-free either way.
#   require 'scout/text/ner/rnorm/entrez'
