# Ported from rbbt-text 1.6.0: lib/rbbt/ner/NER.rb (plan D2 row 16, port).
# Swaps: requires -> scout; the class is nested under Scout::Text per D1.
#   NOTE: this file keeps its upstream NAME `NER.rb` (plan row 16 note) while the
#   constant it defines is `Scout::Text::NER`.
# No behavior changes.
require 'scout/text/segment'
require 'scout/text/segment/named_entity'
require 'scout/text/segment/segmented'

module Scout
  module Text
    class NER
      def entities(text, protect = false, *args)
        case
        when Array === text
          text.collect do |element|
            matches = entities(element, protect, *args)
            matches.each{|match|
              match.offset += element.offset if match.offset and element.offset
            }
            matches
          end.flatten
        when (Segmented === text and protect)
          entities(text.split_segments(true), protect, *args)
        else
          match(text, *args)
        end
      end
    end
  end
end
