# Ported from rbbt-text 1.6.0: lib/rbbt/ner/rnorm/cue_index.rb (plan D2 row 32,
# port-with-fixes).
#
# Swaps (rbbt -> scout):
# - `require 'rbbt/util/simpleDSL'` -> vendored `scout/text/support/simple_dsl`
#   through `scout/text` (SimpleDSL namespaced as `Scout::Text::SimpleDSL`).
# - `Rbbt.share.rnorm.cue_default.produce` -> `Scout::Text.share.rnorm["cue_default"]`
#   (bracket form; directory-chain trap, plan D1) — kept lazy (produce on
#   default-init only, exactly as upstream).
# - Class `CueIndex` nested under `Scout::Text`.
#
# No behavior changes.
require 'scout-essentials'
require 'scout/text'
require 'scout/text/support/simple_dsl'
require 'set'

module Scout
  module Text
    class CueIndex
      include Scout::Text::SimpleDSL

      class LexiconMissingError < StandardError; end

      def define(name, *args, &block)
        @rules << [name,block]
        nil
      end

      def initialize(file = nil, &block)
        @rules   = []

        file ||= Scout::Text.share.rnorm["cue_default"].produce if !file && !block

        file = file.find if file.respond_to? :find
        load_config(:define, file, &block)
      end

      def config
        @config[:define]
      end


      def cues(word)
        @rules.collect{|rule|
          c = rule[1].call(word)
          c = [c] unless  c.is_a? Array
          c
        }
      end

      def clean(max)
        @indexes.each{|index|
          remove = []
          index.each{|key,values|
            remove << key if values.length > max
          }
          remove.each{|key|
            index.delete(key)
          }
        }
      end

      def load(file, max_candidates = 50)
        @indexes = Array.new(@rules.size){Hash.new}
        data = TSV === file ? file : TSV.open(file, :type => :flat, :unnamed => true)
        data.each{|code, values|
          values.each{|value|
            cues(value).each_with_index{|cue_list,i|
              cue_list.each{|cue|
                @indexes[i][cue] ||= Set.new
                @indexes[i][cue]  << code unless @indexes[i][cue].include? code
              }
            }
          }
        }
        clean(max_candidates) if max_candidates
        nil
      end

      def match(name)
        raise LexiconMissingError, "Load Lexicon before matching" unless @indexes

        cues = cues(name)
        @indexes.each_with_index{|index,i|
          best = []
          cues[i].each{|cue|
            best << index[cue].to_a if index[cue]
          }
          return best.flatten if best.any?
        }

        return []
      end

    end
  end
end
