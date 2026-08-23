# Ported from rbbt-text 1.6.0: lib/rbbt/document.rb — WORKING TREE version, i.e. the
# upstream file at research/raw/ ALREADY includes the uncommitted document.rb fix
# (research/raw is a snapshot of the rbbt-text working tree @ d6fc1d0 + that fix).
# See research/porting-plan.md D2 row 12 and research/baseline/rbbt-text-uncommitted.diff.
#
# Changes vs upstream: requires routed to scout (never rbbt-util); the commented-out
# `String#docid` block at the bottom was DROPPED (plan row 12 note: drop dead
# commented block).
#
# ScoutCoder: scout-gear Entity supports `property :x => :both` (single + array paths
# verified W1 probe); `Misc.digest` replaces rbbt's digest helper; `Persist::CONNECTIONS`
# exists in scout-essentials persist.rb:31.
require 'scout-gear'

module Scout
module Text

module DocID
  extend Entity
  self.annotation :corpus

  class << self
    attr_accessor :default_corpus
  end

  def id
    self
  end

  def corpus_path
    annotation_hash[:corpus] || DocID.default_corpus
  end

  def corpus
    @corpus_index ||= begin
                        case corpus_path
                        when Path
                          Document::Corpus.setup corpus_path.find
                        when String
                          Document::Corpus.setup corpus_path.find
                        else
                          corpus_path
                        end
                      end
  end


  property :to do |type|
    namespace, code = self.split(":")
    DocID.setup([namespace, code, "title"] * ":", :corpus => corpus)
  end

  property :document => :both do
    if Array === self
      namespace, id, type = nil, nil, nil
      docs = self.collect do |docid|
        self.corpus[docid]
      end
      Document.setup(docs, :corpus => corpus)
    else
      text = self.corpus[self]
      namespace, id, type = self.split(":")
      Document.setup(text, :namespace => namespace, :code => id, :type => type, :corpus => corpus)
    end
  end
end

module Document
  extend Entity
  self.annotation :namespace, :code, :type, :corpus

  def docid(corpus=nil)
    digest = Misc.digest(self)
    corpus = self.corpus if corpus.nil?

    DocID.setup([namespace, code, type, digest] * ":", :corpus => corpus)
  end

  property :to do |type|
    docid.to(type).document
  end

  alias id docid
end

end
end
