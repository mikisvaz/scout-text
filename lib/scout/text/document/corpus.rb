# Ported from rbbt-text 1.6.0: lib/rbbt/document/corpus.rb (plan D2 row 14,
# port-with-fixes).
#
# Fixes vs upstream (per plan):
# - B2 (additive claim): upstream `Document::Corpus.claim` RESET @claims
#   (`@claims = {}` then assign), so the second registration wiped the first.
#   Fixed: `@claims ||= {}` then assign. Locked by
#   test/unit/scout/text/document/test_corpus.rb (multi-claim test) in W3.
# - B14 (TC adapter): `read_and_close`/`write_and_close`/`prefix` verified present on
#   scout-gear `Persist.open_tokyocabinet` (extends TSVAdapter; probe W1: round-trip,
#   include?, prefix all work). `Persist::TSVAdapter` is a top-level module in
#   scout-gear (NOT namespaced under Persist), so the `corpus.extend
#   Persist::TSVAdapter` line is corrected to `corpus.extend TSVAdapter`.
# - Hash corpus (in-memory tests): a plain Hash extended with TSVAdapter +
#   persistence_path set works for read_and_close/write_and_close round-trips
#   (probe W1 C), so `Document::Corpus.setup({})` stays usable in unit tests.
#
# ScoutCoder: see above; also `String#force_encoding` kept verbatim.
require 'scout/text/document'

module Scout
module Text

module Document::Corpus

  def self.setup(corpus)
    corpus = Persist.open_tokyocabinet(corpus, false, :single, "BDB") if String === corpus
    corpus.extend Document::Corpus unless Document::Corpus === corpus
    corpus.extend TSVAdapter unless TSVAdapter === corpus
    corpus.close
    corpus
  end

  def add_document(document)
    docid = document.docid
    self.read_and_close do
      return self[docid] if self.include?(docid)
    end
    self.write_and_close do
      self[docid] = document
    end
  end

  def docids(*prefix)
    prefix = prefix * ":"
    prefix += ":" unless prefix == :all || prefix == "all" || prefix[-1] == ":"
    docids = self.read_and_close do
      prefix == "all" ? self.keys : self.prefix(prefix)
    end
    DocID.setup(docids, :corpus => self)
  end

  def documents(*prefix)
    self.docids(*prefix).document
  end

  def [](*args)
    docid, *rest = args

    res = self.read_and_close do
      super(*args)
    end

    res.force_encoding(Encoding.default_external) if res
    return res if args.length > 1

    namespace, id, type  = docid.split(":")

    if res.nil?
      if Document::Corpus.claims && Document::Corpus.claims.include?(namespace.to_s)
        res = self.instance_exec(id, type, &Document::Corpus.claims[namespace.to_s])
      end
    end

    res.force_encoding(Encoding.default_external) if res
    Document.setup(res, namespace, id, type, self) unless res.nil?

    res
  end

  class << self
    attr_accessor :claims
    # B2 FIX: upstream reset the whole registry on every call (`@claims = {}`),
    # silently wiping previously registered namespaces. Additive now.
    def claim(namespace, &block)
      @claims ||= {}
      @claims[namespace.to_s] = block
    end
  end

end

end
end
