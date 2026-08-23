# Port of rbbt-text 1.6.0 lib/rbbt/ner/pubtator.rb (plan row 28, action port-with-fixes).
#
# Fixes applied (plan §6 + W8 row notes):
# - B3 greek path: `Misc.greek_characters` (text/misc.rb) now reads
#   `Scout::Text.share.text["greek.tsv"]` with the bracket form; the Pubtator
#   alignment pass consumes `Misc.greek_characters` as before.
# - `require 'rest-client'` rescue-wrapped with an informative error on use
#   (same optional-dependency pattern as stemmer / scout-python): the gem is a
#   scout-text runtime dependency in the gemspec, but the module must still load
#   when it is absent (e.g. stripped environments).
#
# ScoutCoder:
# - requires -> scout; `Pubtator` -> `Scout::Text::Pubtator`.
# - The upstream test hit the live pubtator API (`:network`). The parsing +
#   alignment logic is unit-tested offline against a RECORDED response body
#   (`test/fixtures/pubtator/sample.txt`) by stubbing the single network call.
require 'scout/text/segment'
require 'scout/text/segment/named_entity'
require 'scout/text/segment/transformed'
require 'scout/text/text/misc'
begin
  require 'rest-client'
  REST_AVAILABLE = true
rescue LoadError
  REST_AVAILABLE = false
end

module Scout
  module Text
    module Pubtator
      PUBTATOR_URL="https://www.ncbi.nlm.nih.gov/research/pubtator-api/publications/export/pubtator"

      def self.require_rest!
        if ! REST_AVAILABLE
          raise "rest-client gem is required for Scout::Text::Pubtator; add it to your Gemfile (runtime dep of scout-text)"
        end
      end

      # Single seam for the HTTP POST so unit tests can stub a recorded body.
      def self.post_payload(payload)
        require_rest!
        RestClient.post(PUBTATOR_URL, payload, {content_type: 'json', accept: 'json'}).body
      end

      def self.pubtator_entities(pmids, concepts = ['gene'], alignments = nil)

        texts = {}
        entities = {}

        last = nil
        Misc.chunk(pmids, 1000) do |chunk|
          time = Time.now
          if last
            diff = time - last
            if diff < 3
              sleep(3 - diff)
            end
          end
          last = time

          response = post_payload({pmids: chunk, concepts: concepts}.to_json)
          response.split("\n").each do |line|
            next if line.empty?
            if line =~ /^\d+\|/
              pmid, text_type, content = line.split("|")
              texts[pmid] ||= []
              texts[pmid] << content
            else
              pmid, start, eend, literal, type, code = line.split("\t")
              ne = NamedEntity.setup(literal, code: code, type: type, offset: start.to_i)
              entities[pmid] ||= []
              entities[pmid] << ne
            end
          end
        end

        if alignments
          new_entities = {}
          entities.each do |pmid,list|
            text = texts[pmid] * " "
            alignment = alignments[pmid]
            raise "Alignment for #{pmid} not found" if alignment.nil?
            greek_characters = Misc.greek_characters
            new_list = Transformed.with_transform(alignment, greek_characters.keys, lambda{|k| greek_characters[k] }) do
              list.collect do |entity|
                begin
                  Segment.relocate(entity, text, alignment, 10)
                  entity
                rescue Exception
                  Log.low "Entity #{entity} (#{entity.range}) not found in alignment text for #{pmid}"
                  next
                end
              end
            end
            new_entities[pmid] = new_list.compact
          end
          entities = new_entities
        end

        entities
      end
    end
  end
end
