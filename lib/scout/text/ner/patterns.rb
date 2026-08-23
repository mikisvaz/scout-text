# Port of rbbt-text 1.6.0 lib/rbbt/ner/patterns.rb (plan row 27, action port-with-fixes).
#
# ScoutCoder:
# - `require 'stemmer'` rescue-wrapped (stemming is optional): a clear
#   NotImplementedError is raised on USE of the stem: chunk pattern when the gem
#   is absent (the gem IS a runtime dep, this is belt-and-braces like bow.rb).
# - uses the LIVE `scout/text/relationship.rb` (B9: the dead Entity-side
#   segment/relationship.rb stays quarantined) and the FIXED nlp.rb (B1).
# - requires -> scout; PatternRelExt -> Scout::Text::PatternRelExt.
require 'scout/text/segment/named_entity'
require 'scout/text/segment/segmented'
require 'scout/text/segment/transformed'
require 'scout/text/ner/regexpNER'
require 'scout/text/ner/token_trieNER'
require 'scout/text/nlp/nlp'
require 'scout/text/relationship'
begin
  require 'stemmer'
  STEMMER_MISSING = false
rescue LoadError
  # Optional: the stem: chunk-pattern matcher raises on use instead of at load.
  STEMMER_MISSING = true
end

module Scout
  module Text

    class PatternRelExt
      def self.simple_pattern(sentence, patterns, type = nil)
        patterns = Array === patterns ? patterns : [patterns]
        type ||= "Simple Pattern"
        regexpNER = RegExpNER.new type => patterns.collect{|p| /#{p}/}
        segments = sentence.segments
        segments = segments.values.flatten if Hash === segments
        Transformed.with_transform(sentence, segments, Proc.new{|s| s.entity_type.to_s.upcase}) do |sentence|
          regexpNER.entities(sentence)
        end
      end


      # Chunk-pattern key -> matcher Proc. `stem:` keys need the optional stemmer;
      # raise a clear error if it is missing rather than a NoMethodError.
      def self.transform_key(key)
        case
        when key =~ /(.*)\[entity:(.*)\]/
          chunk_type, chunk_value = $1, $2
          annotation_types = chunk_value.split(",")
          Proc.new{|chunk| (chunk_type == "all" or (Array === chunk.type ? chunk.type.include?(chunk_type) : chunk.type == chunk_type)) and 
            ((Hash === chunk.segments ? chunk.segments.values.flatten : chunk.segments).flatten.select{|a| NamedEntity === a}.collect{|a| a.type.to_s}.flatten & annotation_types).any? }

        when key =~ /(.*)\[code:(.*)\]/
          chunk_type, chunk_value = $1, $2
          annotation_codes = chunk_value.split(",")
          Proc.new{|chunk| (chunk_type == "all" or (Array === chunk.type ? chunk.type.include?(chunk_type) : chunk.type == chunk_type)) and 
            ((Hash === chunk.segments ? chunk.segments.values.flatten : chunk.segments).select{|a| NamedEntity === a}.collect{|a| a.code}.flatten & annotation_codes).any? }

        when key =~ /(.*)\[stem:(.*)\]/
          chunk_type, chunk_value = $1, $2
          Proc.new{|chunk|
            raise NotImplementedError, "the 'stemmer' gem is required for [stem:...] chunk patterns; add it to your Gemfile (runtime dep of scout-text)" if STEMMER_MISSING
            (chunk_type == "all" or (Array === chunk.type ? chunk.type.include?(chunk_type) : chunk.type == chunk_type)) and
            chunk.split(/\s+/).select{|w| w.stem == chunk_value.stem}.any?}

        when key =~ /(.*)\[(.*)\]/
          chunk_type, chunk_value = $1, $2
          Proc.new{|chunk| (chunk_type == "all" or (Array === chunk.type ? chunk.type.include?(chunk_type) : chunk.type == chunk_type)) and 
            chunk.parts.values.select{|a| a == chunk_value}.any?}

        else
          key
        end
      end

      def self.transform_index(index)
        new = {}

        index.each do |key,next_index|
          if Hash === next_index
            new_key = transform_key(key)
            if Proc === new_key
              new[:PROCS] ||= {}
              new[:PROCS][new_key] = transform_index(next_index)
            else
              new[new_key] = transform_index(next_index)
            end
          else
            new[transform_key(key)] = next_index
          end
        end

        new
      end

      def self.prepare_chunk_patterns(token_trie, patterns, type = nil)
        token_trie.merge(transform_index(TokenTrieNER.process({}, patterns)), type)
      end

      attr_accessor :token_trie, :type
      def new_token_trie
        @token_trie = TokenTrieNER.new({})
      end

      def token_trie
        @token_trie || new_token_trie
      end


      def slack(slack)
        @token_trie.slack = slack
      end

      def initialize(patterns, slack = nil, type = nil)
        patterns = case
                   when (Hash === patterns or TSV === patterns)
                     patterns
                   when Array === patterns
                     {:Relation => patterns}
                   when String === patterns
                     {:Relation => [patterns]}
                   end

        @type = type

        tokenized_patterns = {}

        patterns.each do |key, values|
          tokenized_patterns[key] = values.collect do |v| 
            Token.tokenize(v, /(NP\[[^\]]+\])|\s+/) 
          end
        end

        PatternRelExt.prepare_chunk_patterns(new_token_trie, tokenized_patterns, type)
        token_trie.slack = slack || Proc.new{|t| t.type != 'O'}
      end

      def match_chunks(chunks)
        token_trie.match(chunks).each do |match|
          match.extend Relationship
        end
      end

      def match_sentences(sentences)
        sentence_chunks = NLP.gdep_chunk_sentences(sentences)

        sentences.zip(sentence_chunks).collect do |sentence, chunks|
          annotation_index = Segment.index(sentence.segments)
          chunks.each do |chunk|
            Segmented.setup(chunk, annotation_index[chunk.range])
          end

          match_chunks(chunks)
        end
      end

    end

  end
end
