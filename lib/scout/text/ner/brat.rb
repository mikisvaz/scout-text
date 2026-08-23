# Ported from rbbt-text 1.6.0: lib/rbbt/ner/brat.rb (plan D2 row 19,
# port-with-fixes).
# Fix applied (plan row 19 / B-note): dropped the dead `Rbbt.claim
# Rbbt.software.opt.Brat` line — upstream never uses that install (no code path
# requires the brat server); the parser is pure Ruby over .ann text. The parser
# itself is a verbatim port.
# Swaps: requires -> scout; modules nested under Scout::Text.
require 'scout/text/segment/named_entity'
require 'scout/text/relationship'
module Scout
  module Text
    module Brat
      def self.load(file)
        entities = {}
        relationships = {}
        entity_ids = {}
        TSV.traverse file, :type => :array do |line|
          id, info, literal = line.split("\t")
          case id[0]
          when "T"
            type, start, eend = info.split(" ")
            entities[id] = NamedEntity.setup(literal, :offset => start.to_i, :type => type)
          when "#"
            type, id = info.split(" ")
            entities[id].code = literal unless entities[id].nil?
          when "R"
            type, *args = info.split(" ")
            tf, tg = args.collect{|e| e.split(":").last }
            tf = entities[tf]
            tg = entities[tg]
            relationship = Relationship.setup([tf,tg] * "~" + "#" + type, :terms => [tf,tg], :type => type)
            relationships[id] = relationship
          end
        end
        [entities.values, relationships.values]
      end
    end
  end
end
