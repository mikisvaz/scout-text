# Port of rbbt-text 1.6.0 lib/rbbt/document/corpus/pubmed.rb (plan row 15,
# action port-with-fixes).
#
# Adopted decision U2: this is the OPTIONAL pubmed adapter. The upstream file
# did `require 'rbbt/sources/pubmed'` at the top; here that require sits inside
# a `begin/rescue LoadError` and the `PMID` claim is registered ONLY when
# rbbt-sources is actually loadable. Without the gem the file loads cleanly and
# the corpus simply has no PMID claim — `require 'scout-text'` stays free of
# every rbbt gem (one of the two sanctioned rescue-wrapped requires, plan D4).
#
# Porting swaps (rbbt -> scout):
# - `require 'rbbt/document/corpus'` -> `require 'scout/text/document/corpus'`
#   (brings Document::Corpus into `Scout::Text`'s lexical scope).
# - `module Document::Corpus` -> `module Scout::Text::Document::Corpus` —
#   lexical resolution keeps `Document`, `Log` etc. resolving correctly.
# - `Document.setup(...)` calls unchanged (they hit Scout::Text::Document).
#
# Not ported: nothing. The full add_pmid/add_pubmed_query logic is verbatim.
module Scout
  module Text
    module Document
      module Corpus
        PUBMED_NAMESPACE = "PMID"

        # Register the adapter: returns true when rbbt-sources answered.
        def self.register!
          return false if defined?(@@registered) && @@registered
          begin
            require 'rbbt/sources/pubmed'
          rescue LoadError
            Log.low "scout-text: rbbt-sources not available - PubMed adapter inactive (require 'scout/text/document/corpus/pubmed' then Scout::Text::Document::Corpus.register! after installing rbbt-sources)"
            return false
          end
          self.claim "PMID" do |id, type, update|
            Log.debug "Claiming #{id}"
            self.add_pmid(id, type, update)
          end
          @@registered = true
          true
        end

        def add_pmid(pmid, type = :title_and_abstract, update = false)
          type = :title_and_abstract if type.nil?

          if ! (update || Array === pmid)
            id = [PUBMED_NAMESPACE, pmid, type].collect{|e| e.to_s}*":"
            documents = self.documents(id)
            return documents.first if documents.any?
          end

          pmids = Array === pmid ? pmid : [pmid]
          type = nil if String === type and type.empty?

          res = PubMed.get_article(pmids).collect do |pmid, article|
            document = if type.to_sym == :abstract
                         Document.setup(article.abstract || "", PUBMED_NAMESPACE, pmid, type.to_sym, self, :corpus => self)
                       elsif type.to_sym == :title
                         Document.setup(article.title || "", PUBMED_NAMESPACE, pmid, type.to_sym, self)
                       elsif type.to_sym == :title_and_abstract
                         title = article.title
                         abstract = article.abstract

                         if title.nil? || title == ""
                           text = article.abstract
                           text = "" if text.nil?
                         else
                           title = title + "." unless title.end_with?(".")
                           text = title + " " + abstract if abstract && ! abstract.empty?
                         end

                         Document.setup(text, PUBMED_NAMESPACE, pmid, type.to_sym, self)
                       else
                         raise "No FullText available for #{ pmid }" if article.full_text.nil?
                         Document.setup(article.full_text, PUBMED_NAMESPACE, pmid, :fulltext, self, :corpus => self)
                       end
            Log.debug "Loading pmid #{pmid}"
            add_document(document) if document
            document
          end

          if Array === pmid
            corpus = res.first.corpus if res.first
            Document.setup(res, :corpus => corpus)
          else
            res = res.first
          end

          res
        end

        def add_pubmed_query(query, max = 3000, type = nil)
          pmids = PubMed.query(query, max)
          add_pmid(pmids, type)
        end
      end
    end
  end
end

# Auto-register when the optional dependency is present (U2: silent, rescue-
# wrapped; the main require chain pulls this file in but NOT rbbt-sources).
Scout::Text::Document::Corpus.register!
