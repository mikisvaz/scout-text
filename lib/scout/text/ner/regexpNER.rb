# Ported from rbbt-text 1.6.0: lib/rbbt/ner/regexpNER.rb (plan D2 row 29,
# port-with-fixes).
# Fixes applied:
#   - B5: deleted upstream line 47, the dead `chunks = Segment.split(text, [])`
#     that unconditionally overwrote the split_on_matches chunking above it. With
#     the dead line gone, split_on_matches actually protects prior matches.
#   - `include SimpleDSL` -> `include Scout::Text::SimpleDSL` (vendored, D3).
# Swaps: class nested under Scout::Text per D1.
require 'scout/text/ner/NER'
require 'scout/text/support/simple_dsl'

module Scout
  module Text
    class RegExpNER < NER
      include Scout::Text::SimpleDSL

      def self.match_regexp(text, regexp, type = nil)
        matches = []
        start = 0
        while matchdata = text.match(regexp)
          pre   = matchdata.pre_match
          post  = matchdata.post_match

          if matchdata.named_captures.any?
            match = matchdata[0]
            code = matchdata.named_captures.collect{|k,v| [k,v] * "=" } * ";"
            NamedEntity.setup(match, :offset => pre.length + start, :entity_type => type, :code => code)
            matches << match
            eend = match.length + pre.length
            text = text[eend..-1]
            start += match.length + pre.length
          elsif matchdata.captures.any?
            match = matchdata.captures.first
            offset, eend = matchdata.offset(1)
            NamedEntity.setup(match, :offset => start + offset, :entity_type => type)
            matches << match
            start += offset + match.length
            text = text[eend..-1]
          else
            match = matchdata[0]
            NamedEntity.setup(match, :offset => pre.length + start, :entity_type => type)
            matches << match
            eend = match.length + pre.length
            text = text[eend..-1]
            start += match.length + pre.length
          end
        end

        matches
      end

      def self.match_regexp_list(text, regexp_list, type = nil, split_on_matches = false)
        matches = []

        regexp_list.each do |regexp|
          chunks = split_on_matches ? Segment.split(text, matches) : Segment.split(text, [])
          chunks.each do |chunk|
            new_matches = match_regexp(chunk, regexp, type)
            new_matches.each do |match| match.offset += chunk.offset; matches << match end
          end
        end

        matches
      end

      def self.match_regexp_hash(text, regexp_hash, split_on_matches = false)
        matches = []

        regexp_hash.each do |type, regexp_list|
          regexp_list = [regexp_list] unless Array === regexp_list
          chunks = split_on_matches ? Segment.split(text, matches) : Segment.split(text, [])
          chunks.each do |chunk|
            chunk_offset = chunk.offset
            match_regexp_list(chunk, regexp_list, type, split_on_matches).each do |match|
              match.offset = match.offset + chunk_offset;
              matches << match
            end
          end
        end

        matches
      end

      attr_accessor :regexps, :split_on_matches
      def initialize(regexps = {})
        @regexps = regexps.collect{|p| p }
      end

      def token_score(*args)
        1
      end

      def __define_regexp_hook(name, regexp, *args)
        @regexps << [name, regexp]
      end

      def define_regexp(*args, &block)
        load_config("__define_regexp_hook", *args, &block)
      end

      def add_regexp(list = {})
        @regexps.concat list.collect
      end

      def match(text)
        matches = RegExpNER.match_regexp_hash(text, @regexps, @split_on_matches)
        matches.collect do |m|
          NamedEntity.setup(m, :offset => m.offset, :type =>  m.type, :code => m.code || m)
        end
      end

    end
  end
end
