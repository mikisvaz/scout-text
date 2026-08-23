# Ported from rbbt-text 1.6.0: lib/rbbt/ner/ngram_prefix_dictionary.rb (plan D2
# row 24, port-with-fixes).
# Fixes applied (plan row 24):
#   - Dropped `require 'inline'` + the RubyInline C helpers `is_stop_letter` and
#     `fast_start_with`; replaced with plain Ruby equivalents (see
#     `self.fast_start_with` / `self.is_stop_letter` below) so the gem carries no
#     compile step. Semantics preserved:
#       * is_stop_letter: space/newline/CR or a STOP_LETTERS char.
#       * fast_start_with(str, cmp, byte_offset): bytes at byte_offset match cmp
#         AND (cmp ends the string OR the byte after is a stop letter).
#         NOTE the upstream C compares `memcmp(RSTRING_PTR(str) + offset, ...)`
#         and tests `length_cmp - offset == length_str` — a byte-arithmetic quirk
#         that, for offset>0 and cmp reaching the end, is "cmp ends the string".
#         The Ruby port keeps that intent via `cmp.length == str.bytesize -
#         byte_offset` (see w4-execution.md deviation d3 for the byte-vs-char
#         note; offsets passed in are byte offsets by construction).
#   - B11: `Misc.is_filename?` (unavailable in scout) -> `String === file &&
#     File.exist?(file)`.
# Swaps: class nested under Scout::Text per D1; requires -> scout.
require 'scout-essentials'
require 'scout/tsv'
require 'scout/text/segment'
require 'scout/text/segment/token'
require 'scout/text/ner/NER'


# This code was adapted from Ashish Tendulkar (ASK MARTIN)
module Scout
  module Text
    class NGramPrefixDictionary < NER
      STOP_LETTERS = %w(\' " ( ) { } [ ] - ? ! < ; : > . ,)
      STOP_LETTER_CHAR_VALUES = STOP_LETTERS.collect{|l| l[0]} + ["\n", "\r", " "].collect{|l| l[0]}
      LETTER_REGEXP = Regexp.compile(/[#{Regexp.quote((STOP_LETTERS + ["\n", "\r", " "]) * "")}]/)

      def self.is_stop_letter(char)
        case char
        when ' ', "\n", "\r"
          true
        else
          STOP_LETTERS.include?(char)
        end
      end

      def self.fast_start_with(str, cmp, byte_offset)
        return false unless str.bytesize >= byte_offset + cmp.bytesize
        return false unless str.byteslice(byte_offset, cmp.bytesize) == cmp
        rest = str.bytesize - byte_offset
        return true if cmp.bytesize == rest
        nxt = str.byteslice(byte_offset + cmp.bytesize, 1)
        is_stop_letter(nxt)
      end

      def self.process_stream(stream, case_insensitive = false)
        index = {}

        while line = stream.gets
          names = line.split(/\t|\|/).select{|n| not n.empty?}.compact
          code = names.shift

          names.each do |name|
            name = name.downcase if case_insensitive
            ngram = name[0..2].strip
            index[ngram] ||= []
            index[ngram] << [name, code]
          end
        end

        index
      end

      def self.process_hash(hash, case_insensitive = false)
        index = {}

        hash.monitor = true if hash.respond_to? :monitor
        hash.unnamed = true if hash.respond_to? :unnamed
        method = hash.respond_to?(:through)? :through : :each

        hash.send(method) do |code, names|
          names.each do |name|
            name = name.downcase if case_insensitive
            ngram = name[0..2].strip
            index[ngram] ||= []
            index[ngram] << [name, code]
          end
        end

        index
      end


      def self.match(index, text)
        return [] if text.nil? or text.empty?

        matches = []

        text_offset = 0
        text_chars = text.chars.to_a
        text_length = text.length
        while (not text_offset.nil?) and text_offset < text_length
          if STOP_LETTER_CHAR_VALUES.include? text[text_offset]
            text_offset += 1
            next
          end
          ngram =  text.slice(text_offset, 3).strip
          text_byte_offset = text_offset == 0 ? 0 : text[0..text_offset-1].bytesize

          found = nil
          if index.include? ngram
            diff = text_length - text_offset
            # Match with entries
            index[ngram].each do |name, code|
              if name.length <= diff
                if fast_start_with(text, name, text_byte_offset)
                  found = [name.dup, code, text_offset]
                  break
                end
              end
            end
          end

          if found.nil?
            text_offset = text.index(LETTER_REGEXP, text_offset)
            text_offset += 1 unless text_offset.nil?
          else
            matches << found
            text_offset += found.first.length
          end
        end

        matches
      end


      attr_accessor :index, :type, :case_insensitive
      def initialize(file, type = nil, case_insensitive = false)
        @type = type
        @case_insensitive = case_insensitive
        case
        when (TSV === file or Hash === file)
          Log.debug("Ngram Prefix Dictionary. Loading of lexicon hash started.")
          @index = NGramPrefixDictionary.process_hash(file, case_insensitive)
        when Path === file
          Log.debug("Ngram Prefix Dictionary. Loading of lexicon file started: #{ file }.")
          @index = NGramPrefixDictionary.process_stream(file.open, case_insensitive)
        when (String === file && File.exist?(file))
          Log.debug("Ngram Prefix Dictionary. Loading of lexicon file started: #{ file }.")
          @index = NGramPrefixDictionary.process_stream(Open.open(file))
        when StreamIO === file
          Log.debug("Ngram Prefix Dictionary. Loading of lexicon stream started.")
          @index = NGramPrefixDictionary.process_stream(file, case_insensitive)
        else
          raise "Format of lexicon not understood: #{file.inspect}"
        end

        Log.debug("Ngram Prefix Dictionary. Loading done.")
      end

      def match(text)
        matches = NGramPrefixDictionary.match(index, (case_insensitive ? text.downcase : text)).collect{|name, code, offset|
          NamedEntity.setup(name, :offset => offset, :entity_type => type, :code => code)
        }

        if case_insensitive
          matches.each{|m| m.replace(text[m.range])}
          matches
        else
          matches
        end
      end
    end
  end
end
