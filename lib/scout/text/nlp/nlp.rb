# Ported from rbbt-text 1.6.0: lib/rbbt/nlp/nlp.rb (plan D2 row 35, port-with-fixes).
#
# Fixes vs upstream (plan B1):
# - DELETED `extend LocalPersist` + `self.local_persist_dir = '/tmp/crap'`: scout-essentials
#   has no LocalPersist, so upstream `require 'rbbt/nlp/nlp'` raised NameError at load time.
#   Locking test: unit/scout/text/nlp/test_load.rb (bare require raises nothing).
# - The `local_persist(:Chunks, ...) call (upstream :103) is replaced with
#   `Persist.persist(Digest::MD5.hexdigest(input), :string, :prefix => 'nlp', :dir => Scout::Text.tmp.nlp.find)`.
#   NOTE the upstream cache-name `:Chunks` is dropped (content-addressed instead);
#   ScoutCoder: scout `Persist.persist(name, type, options, &block)` (no LocalPersist);
#   memory mode is the default when no :path/:file/:dir is given, so gdep parses of the
#   same input within a process stay cached (in-process) exactly like the old LocalPersist.
#
# Swaps (rbbt -> scout):
# - requires -> scout equivalents.
# - `Rbbt.claim Rbbt.software.opt.Gdep` -> `Scout::Text.claim Scout::Text.software.opt.Gdep`.
# - `Rbbt.software.opt.Gdep` -> `Scout::Text.software.opt.Gdep`.
# - `Misc.in_dir` -> `Misc.in_dir` (present in scout-essentials).
# - `NLP` nested under `Scout::Text`.
#
# No other behavior changes. Real gdep parses are :gdep-tagged integration tests.
require 'scout-essentials'
require 'scout/text'
require 'scout/text/segment'
require 'scout/text/segment/segmented'
require 'scout/text/nlp/genia/sentence_splitter'
require 'digest/md5'

module Scout
  module Text
    module NLP

      Scout::Text.claim Scout::Text.software.opt.Gdep, :install, Scout::Text.share.install.software.Gdep.find

      NEW_LINE_MASK = "\t\t \t  \t"

      module GdepToken
        extend Annotation
        include Segment
        self.annotation :num, :lemma, :chunk, :pos, :bio, :link, :dep
      end

      module GdepChunk
        extend Annotation
        include Segment
        self.annotation :type, :parts
      end

      def self.merge_vp_chunks(chunk_list)
        vp = nil
        new_chunks = []
        chunk_list.each do |chunk|
          if chunk.type =~ /^VP/
            if vp.nil?
              vp = chunk
            else
              vp << chunk
              vp.parts.concat chunk.parts
            end
          else
            new_chunks << vp if not vp.nil?
            new_chunks << chunk
            vp = nil
          end
        end

        new_chunks
      end

      def self.gdep_chunks(sentence, segment_list)
        chunks = []

        chunk_start = "B"[0]
        chunk_inside = "I"[0]

        last = GdepToken.setup("LW")

        chunk_segments = []
        segment_list.each do |segment|
          if segment.chunk[0] == chunk_inside and not segment.offset.nil?
            chunk_segments << segment
          else
            if chunk_segments.any?
              cstart = chunk_segments.first.offset
              cend = chunk_segments.last.end
              chunk = sentence[cstart..cend]
              GdepChunk.setup(chunk, cstart, last.chunk.sub(/^.-/,''), chunk_segments)
              chunks << chunk
            end

            if segment.offset.nil?
              chunk_segments = []
            else
              chunk_segments = [segment]
            end
          end
          last = segment
        end

        if chunk_segments.any?
          cstart = chunk_segments.first.offset
          cend = chunk_segments.last.end
          chunk = sentence[cstart..cend]
          GdepChunk.setup(chunk, cstart, last.chunk.sub(/^.-/,''), chunk_segments)
          chunks << chunk
        end


        chunks
      end

      def self.gdep_parse_sentences(sentences)
        sentences = Array === sentences ? sentences : [sentences]

        input = sentences.collect{|sentence| sentence.gsub(/\n/, NEW_LINE_MASK)} * "\n"
        sentence_tokens = TmpFile.with_file(input) do |fin|
          # B1 swap: LocalPersist -> scout Persist (in-process memory by default;
          # :dir pins it to the gem tmp when a file-backed cache is wanted).
          out = Persist.persist(Digest::MD5.hexdigest(input), :string, :prefix => 'nlp', :dir => Scout::Text.tmp.nlp.find) do
            CMD.cmd("cd #{Scout::Text.software.opt.Gdep.produce.find}; ./gdep #{ fin }").read
          end

          out.split(/^$/).collect do |sentence|
            tokens = sentence.split(/\n/).collect do |line|
              next if line.empty?
              num, token, lemma, chunk, pos, bio, link, dep = line.split(/\t/)
              GdepToken.setup(token, nil, num, lemma, chunk, pos, bio, link, dep)
            end.compact
          end
        end

        sentences.zip(sentence_tokens).collect do |sentence, tokens|
          Segment.align(sentence, tokens)
        end
      end


      def self.gdep_parse_sentences_extension(sentences)
        require Scout::Text.software.opt.Gdep.produce.ruby["Gdep.so"].find
        gdep = Gdep.new
        if not gdep.gdep_is_loaded
          Misc.in_dir Scout::Text.software.opt.Gdep.produce.find do
            gdep.load_gdep
          end
        end

        sentences = Array === sentences ? sentences : [sentences]

        sentence_tokens = sentences.collect{|sentence|
          Gdep.new.tag(sentence).split(/\n/).collect do |line|
            next if line.empty?
            token, lemma, pos, chunk = line.split(/\t/)
            GdepToken.setup(token, nil, nil, lemma, chunk, pos)
            token
          end.compact
        }

        sentences.zip(sentence_tokens).collect do |sentence, tokens|
          Segment.align(sentence, tokens)
          tokens
        end
      end

      def self.gdep_chunk_sentences(sentences)
        sentences = Array === sentences ? sentences : [sentences]
        NLP.gdep_parse_sentences_extension(sentences).zip(sentences).collect do |segment_list, sentence|
          chunk_list = NLP.gdep_chunks(sentence, segment_list)
          NLP.merge_vp_chunks(chunk_list)
        end
      end
    end
  end
end
