# Ported from rbbt-text 1.6.0: lib/rbbt/nlp/spaCy.rb (plan D2 row 38, port-with-fixes).
# File renamed snake_case (spaCy.rb -> spacy.rb).
#
# Fixes vs upstream:
# - B4: `SpaCy.config` without an explicit target read an UNDEFINED local `targetconfig`
#   (NameError). Now it reads the tmp target actually written inside the TmpFile block.
#   Locking test: unit/scout/text/nlp/test_spacy.rb#test_config_default_target (CMD.cmd
#   stubbed; fake base/target config bodies).
#
# Swaps (rbbt -> scout), per plan D3b/D3c + adopted decision U3:
# - `require 'rbbt/util/python'` -> `require 'scout/python'` (scout-rig ScoutPython),
#   OPTIONALLY: wrapped in begin/rescue LoadError so this file loads without scout-rig;
#   when absent, `SpaCy.nlp`/`SpaCy.chunks` raise a clear RuntimeError on use. scout-rig
#   is NOT a runtime dependency of scout-text.
# - `Paths.dijkstra` -> `Scout::Text::Paths.dijkstra` (vendored, W0).
# - `RbbtPython.run|iterate` -> `ScoutPython.run|iterate`.
# - `SpaCy` nested under `Scout::Text`.
#
# Unit tests exercise the offset/dep/dep_graph/chunk_dep_graph/paths logic with plain
# Ruby doubles (no Python); real runs are :python-tagged integration tests.
require 'scout/text/segment'
require 'scout/text/document'
require 'scout/text/segment/annotation'

module Scout
  module Text
    module SpaCy

      TOKEN_PROPERTIES = %w(lemma_ is_punct is_space shape_ pos_ tag_)
      CHUNK_PROPERTIES = %w(lemma_)

      # D3c: python bridge is optional. `PY_BRIDGE_MISSING` is set when scout-rig is
      # absent; every python-touching entry point funnels through require_python!.
      PY_BRIDGE_MISSING = nil

      # D3c guard: every python-touching entry point funnels through here.
      def self.require_python!
        if PY_BRIDGE_MISSING
          raise "ScoutPython (scout-rig gem, require 'scout/python') is not available. " +
                "Install scout-rig to use Scout::Text::SpaCy. Load failed for: #{PY_BRIDGE_MISSING}"
        end
      end
    end
  end
end

# D3c: attempt the optional python bridge AFTER the module exists (so the guard can be
# flipped from within the module namespace).
begin
  require 'scout/python'
rescue LoadError
  # scout-rig not installed: module stays loaded; SpaCy entry points raise on use.
  Scout::Text::SpaCy::PY_BRIDGE_MISSING = 'scout/python (scout-rig)'
end

module Scout
  module Text
    module SpaCy
      def self.nlp(lang = 'en_core_web_md')
        require_python!
        @@nlp ||= {}
        @@nlp[lang] ||= ScoutPython.run :spacy do
          spacy.load(lang)
        end
      end

      def self.tokens(text, lang = 'en_core_web_sm')
        require_python!

        tokens = []

        nlp = nlp(lang)
        doc = nlp.call(text)

        doc.__len__.times do |i|
          tokens << doc.__getitem__(i)
        end

        tokens
      end

      def self.chunks(text, lang = 'en_core_web_sm')
        require_python!

        tokens = []
        nlp = nlp(lang)

        doc = nlp.call(text)
        chunks = doc.noun_chunks.__iter__

        ScoutPython.iterate chunks do |item|
          tokens << item
        end

        tokens
      end

      def self.segments(text, lang = 'en_core_web_sm')
        docid = text.docid if Document === text
        corpus = text.corpus if Document === text
        tokens = self.tokens(text, lang).collect do |token|
          info = {}
          TOKEN_PROPERTIES.each do |p|
            info[p] = token.instance_eval(p.to_s)
          end
          info[:type] = "SpaCy"
          info[:offset] = token.idx
          info[:dep] = token.dep_ + "->" + token.head.idx.to_s
          info[:docid] = docid if docid
          info[:corpus] = corpus if corpus
          SpaCyToken.setup(token.text, info)
        end

        tokens
      end

      def self.chunk_segments(text, lang = 'en_core_web_sm')
        docid = text.docid if Document === text
        corpus = text.corpus if Document === text
        chunks = self.chunks(text, lang).collect do |chunk|
          info = {}
          CHUNK_PROPERTIES.each do |p|
            info[p] = chunk.instance_eval(p.to_s)
          end
          start = eend =  nil
          deps = []
          ScoutPython.iterate chunk.__iter__ do |token|
            start = token.idx if start.nil?
            eend = start + chunk.text.length if eend.nil?
            deps << token.idx.to_s + ":" + token.dep_ + "->" + token.head.idx.to_s if token.head.idx < start || token.head.idx > eend
          end
          info[:type] = "SpaCy"
          info[:offset] = chunk.__iter__.__next__.idx
          info[:dep] = deps * ";"
          info[:docid] = docid if docid
          info[:corpus] = corpus if corpus
          SpaCySpan.setup(chunk.text, info)
        end

        chunks
      end

      def self.dep_graph(text, reverse = false, lang = 'en_core_web_md')
        tokens = self.segments(text, lang)
        index = Segment.index(tokens)
        associations = {}
        tokens.each do |token|
          type, target_pos = token.dep.split("->")
          target_tokens = index[target_pos.to_i]
          associations[token.segid] = target_tokens
        end

        if reverse
          old = associations.dup
          old.each do |s,ts|
            ts.each do |t|
              associations[t] ||= []
              associations[t] += [s] unless associations[t].include?(s)
            end
          end
        end

        associations
      end

      def self.chunk_dep_graph(text, reverse = false, lang = 'en_core_web_md')
        associations = dep_graph(text, false, lang)

        chunks = self.chunk_segments(text, lang)
        tokens = self.segments(text, lang)
        index = Segment.index(tokens + chunks)

        chunks.each do |chunk|
          target_token_ids = chunk.dep.split(";").collect do|dep|
            type, target_pos = dep.split("->")
            index[target_pos.to_i]
          end.flatten

          target_tokens = target_token_ids.collect do |target_token_id|
            range = Range.new(*target_token_id.split(":").last.split("..").map(&:to_i))
            range.collect do |pos|
              index[pos]
            end.uniq
          end.flatten
          associations[chunk.segid] = target_tokens
        end

        if reverse
          old = associations.dup
          old.each do |s,ts|
            ts.each do |t|
              associations[t] ||= []
              associations[t] += [s] unless associations[t].include?(s)
            end
          end
        end

        associations
      end

      def self.paths(text, source, target, reverse = true, lang = 'en_core_web_md')
        graph = SpaCy.chunk_dep_graph(text, reverse, lang)

        chunk_index = Segment.index(SpaCy.chunk_segments(text, lang))

        source_id = chunk_index[source.offset.to_i].first || source.segid
        target_id = chunk_index[target.offset.to_i].first || target.segid

        # U3: vendored dijkstra (Scout::Text::Paths), not Paths.dijkstra from rbbt-dm.
        path = Scout::Text::Paths.dijkstra(graph, source_id, [target_id])

        return nil if path.nil?

        path.reverse
      end

      # D5 (W7 Critic): config shells out to the `spacy` binary only; it does not
      # need the python bridge, but funnel it through require_python! anyway so a
      # missing spacy install surfaces the same informative error everywhere
      # (paths is exercised in unit tests via the vendored dijkstra directly).
      def self.config(base, target = nil)
        require_python!
        TmpFile.with_file(base) do |baseconfig|
          if target
            # upstream returned the TmpFile.with_file(base) block value (a String
            # path), not the filled config; return what the target now contains.
            CMD.cmd(:spacy, "init fill-config #{baseconfig} #{target}")
            Open.read(target)
          else
            # B4 fix: upstream read an undefined local `targetconfig`; read the tmp
            # target that was actually written instead.
            TmpFile.with_file do |tmptarget|
              CMD.cmd(:spacy, "init fill-config #{baseconfig} #{tmptarget}")
              Open.read(tmptarget)
            end
          end
        end
      end
    end

    module SpaCyToken
      extend Entity
      include SegmentAnnotation

      self.annotation *SpaCy::TOKEN_PROPERTIES
      self.annotation :dep
    end

    module SpaCySpan
      extend Entity
      include SegmentAnnotation

      self.annotation *SpaCy::CHUNK_PROPERTIES
      self.annotation :dep
    end
  end
end
