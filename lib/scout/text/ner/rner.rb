# Port of rbbt-text 1.6.0 lib/rbbt/ner/rner.rb (plan row 30, action port-with-fixes).
#
# ScoutCoder:
# - `require 'CRFPP'` stays LAZY: moved inside NER#initialize, with a rescue that
#   raises an INFORMATIVE RuntimeError (not a leaking LoadError/NameError) telling
#   the user what to install (CRF++ ruby bindings or the bundled third_party path).
# - `Rbbt.share.ner['config.rb']` -> `Scout::Text.share.rner["config.rb"]` (bracket
#   form; the dotted form would descend a directory chain).
# - `Rbbt.datadir` (third_party/crf++ bin + ruby paths, BC2 model) are NOT shipped:
#   train() and NER.new default model are documented as requiring those paths to be
#   present; the BC2 model itself was never shipped by rbbt-text either (documented
#   in the wave log).
# - SimpleDSL -> vendored `Scout::Text::SimpleDSL`; requires -> scout.
require 'scout/text/support/simple_dsl'
require 'scout/open'
require 'scout/tmpfile'
require 'fileutils'

module Scout
  module Text

    class NERFeatures
      include SimpleDSL

      def self.tokens(text)
        text.scan(/
              \w*-?(?:\d*\d[.,]\d\d*|\d+)\w*|
              \w-\w*|
              \w+-[A-Z](?!\w)|
              \w+|
              [.,()\/\[\]{}'"+-]
              /x)
      end

      def self.reverse(text)
        tokens(text).reverse.join(" ")
      end

      def define(name, *args, &block)
        action = args[0] || block ||  /#{name.to_s}s?/i
        raise "Wrong format" unless (action.is_a?(Proc) || action.is_a?(Regexp))

        @types[name.to_s] = action
        @order.push name.to_s

        name.to_s
      end

      attr_accessor :reverse
      def initialize(file = nil, reverse = false, &block)
        @types   = {}
        @order   = []
        @context = []
        @reverse = reverse

        file ||= Scout::Text.share.rner["config.rb"].find if !file && !block

        parse(:define, file, &block)
      end

      def config
        @config[:define]
      end

      def window(positions)
        @window = positions
      end

      def context(name, &block)
        if name.is_a? Array
          @context += name
        else
          @context.push name

          # The block might be wrongly assigned to this function
          # instead of the actual definition, fix that.
          if block
            @types[name] = block
          end
        end
      end

      def direction(dir)
        if dir.to_sym == :reverse
          @reverse = true
        end
      end

      def features(word)
        values = [word]

        @order.each{|features|
          action = @types[features]
          if action.is_a?(Proc)
            values.push(action.call(word))
          else
            m = action.match(word)
            if m
              if m[1]
                values.push(m[1])
              else
                values.push(m != nil)
              end
            else
              values.push(false)
            end
          end
        }
        values
      end

      def template(window=nil)
        window ||= @window || [1,-1]
        template = ""

        i = 1
        @order.each{|feat|
          template += "U#{ feat }: %x[0,#{ i }]\n"

          if @context.include?(feat)
            window.each{|p|
              template += "U#{ feat }##{ p}: %x[#{ p },#{ i }]\n"
            }
          end
          i += 1
        }

        template += "B\n"

        template
      end


      def text_features(text, positive = nil)
        text = self.class.reverse(text) if @reverse
        initial = true
        self.class.tokens(text).collect{|token|
          features = features(token)
          if !positive.nil?
            features << (positive ? (initial ? 1 : 2) : 0)
            initial = false
          end
          features
        }
      end

      def tagged_features(text, mentions)
        mentions ||= []
        mentions = ['IMPOSSIBLE_MATCH'] if mentions.empty?
        re = mentions.collect{|mention|
          Regexp.quote(mention.gsub(/\s+/,' ')).sub(/\\s/,'\s+')
        }.join("|")

        positive = false
        features = []
        chunks = text.split(/(#{re})/)
        chunks.each{|t|
          chunk_features = text_features(t, positive)
          positive = !positive
          if @reverse
            features = chunk_features + features
          else
            features = features + chunk_features
          end
        }
        features
      end

      def train(features, model)
        require 'scout/tmpfile' rescue nil

        tmp_template = TmpFile.tmp_file("template-")
        Open.write(tmp_template,template)

        # Upstream called the CRF++ crf_learn binary shipped under Rbbt.datadir;
        # that path is not shipped here. Users must provide crf_learn on PATH or
        # adjust this command (documented; BC2 model also unshipped upstream).
        cmd = "crf_learn '#{tmp_template}'  '#{features}' '#{model}'"
        system cmd
        Open.write(model + '.config',config)
        FileUtils.rm tmp_template
      end

    end

    class NER

      # Lazy CRFPP require with an informative error (plan row 30): the module
      # still loads without CRF++ installed; NER.new raises RuntimeError pointing
      # at the fix instead of leaking LoadError/NameError.
      CRFPP_MISSING = "CRF++ ruby bindings (require 'CRFPP') not available. Install the CRFPP gem or the CRF++ ruby bindings shipped in third_party/crf++ (not bundled with scout-text)."

      def initialize(model = nil)
        begin
          require 'CRFPP'
        rescue LoadError, NameError
          raise CRFPP_MISSING
        end

        # Upstream default model was Rbbt.datadir + 'ner/model/BC2' — never shipped
        # by rbbt-text (documented); callers must pass their own model path.
        raise "No model given. Upstream default (Rbbt.datadir ner/model/BC2) is not shipped; pass a model path trained with NERFeatures#train." if model.nil?

        @parser = NERFeatures.new(model + '.config')
        @reverse = @parser.reverse
        @tagger = CRFPP::Tagger.new("-m #{ model } -v 3 -n2")
      end

      def extract(text)
        features = @parser.text_features(text)

        @tagger.clear
        features.each{|feats|
          @tagger.add(feats.join(" "))
        }

        @tagger.parse

        found = []
        mention = []

        @tagger.size.times{|i|
          label = @tagger.y(i)
          word  = @tagger.x(i,0)

          if word == ')'
            mention.push(')') if mention.join =~ /\(/
            next
          end

          case label
          when 1
            if mention.any? && ( mention.join(" ").is_special? || mention.select{|m| m.is_special?}.any?)
              found.push(mention)
              mention = []
            end
            mention.push(word)
          when 2
            mention.push(word)
          when 0
            found.push(mention) if mention.any?
            mention = []
          end
        }

        found << mention if mention.any?

        found.collect{|list|
          list = list.reverse if @reverse
          list.join(" ")
        }
      end

    end

  end
end
