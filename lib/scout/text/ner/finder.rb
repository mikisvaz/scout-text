# Ported from rbbt-text 1.6.0: lib/rbbt/ner/finder.rb (plan D2 row 21, port).
# Swaps: requires -> scout (note upstream requires `rbbt/ner/rnorm`, which lands in
# W5 — this file instead requires only what it needs: regexpNER for the Hash
# variant; Normalizer is referenced lazily and is NOT required here, see
# w4-execution.md deviation d2). Class nested under Scout::Text per D1.
require 'scout/text/ner/regexpNER'

module Scout
  module Text
    class Finder

      module Match
        extend Entity
        self.annotation :format
        self.annotation :namespace
        self.annotation :score
      end

      class Instance
        attr_accessor :namespace, :format, :normalizer
        def initialize(path, open_options = {})
          case path
          when TSV
            @namespace = path.namespace
            @format = path.key_field
            @normalizer = Normalizer.new(path)
          when Hash
            @namespace = open_options[:namespace]
            @format = nil
            @normalizer = RegExpNER.new(path)
          else
            open_options = IndiferentHash.add_defaults open_options, :type => :flat
            tsv = TSV.open(path, open_options)
            @namespace = tsv.namespace
            @format = tsv.key_field
            @normalizer = Normalizer.new(tsv)
          end
        end

        def find(name)
          candidates = @normalizer.match(name)
          candidates.collect{|c|
            Finder::Match.setup(c.dup, @format, @namespace, @normalizer.token_score(c, name))
          }
        end
      end

      attr_accessor :instances
      def initialize(path = nil, open_options = {})
        @instances ||= []
        @instances << Finder::Instance.new(path, open_options) unless path.nil?
      end

      def add_instance(path, open_options = {})
        @instances << Finder::Instance.new(path, open_options)
      end

      def find(name)
        @instances.inject([]) do |acc,instance|
          acc += instance.find(name)
        end
      end
    end
  end
end
