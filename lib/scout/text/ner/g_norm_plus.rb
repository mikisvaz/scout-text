# Port of rbbt-text 1.6.0 lib/rbbt/ner/g_norm_plus.rb (plan row 22, action port-with-fixes).
#
# Adopted decision U4: ported behind a `:gnormplus`-tagged software claim — the
# install claim registers normally, but only `:gnormplus`-tagged tests ever
# produce it (unit tests never invoke the java binary).
#
# ScoutCoder:
# - `Rbbt.claim`/`Rbbt.software` -> `Scout::Text.claim`/`Scout::Text.software`.
# - `Rbbt::Config.get(:java_mem, :GNormPlus, ...)` -> scout `Rbbt::Config.get`
#   does not exist; scout reads config via `Scout::Config.get(...)`? — verified:
#   scout-essentials has `Scout::Config.get` (lib/scout/config.rb) with the same
#   `:default =>` option, so the swap is `Scout::Config.get(:java_mem, :GNormPlus,
#   :g_norm_plus, :gnormplus, :gnp, :default => "8G")`.
# - `Misc.fixutf8` exists in scout-essentials Misc (verified) — kept.
# - The `if __FILE__ == $0` block that produces the install at script-run time is
#   kept, with `Rbbt` -> `Scout::Text`.
require 'scout-essentials'              # Resource (Scout::Text extend needs it)
require 'scout/text'                    # Scout::Text module (extend Resource, pkgdir)
require 'scout/text/segment'
require 'scout/text/segment/named_entity'
module Scout
  module Text
    module GNormPlus

      # upstream `Rbbt.software.opt.GNormPlus` equivalent.
      # ScoutCoder: upstream `Rbbt.software.opt.GNormPlus` — in scout,
      # `Scout::Text.software.opt.GNormPlus` reaches Resource#method_missing →
      # `root.send` chain and returns a String-backed Path (`.find`/`.produce`
      # work; verified: find → user-mode software dir). Used directly by the
      # claim and by the `.Dictionary.find`/`.produce.find` references below.
      GNormPlus_software_path = Scout::Text.software.opt.GNormPlus

      Scout::Text.claim GNormPlus_software_path, :install do
        url = "https://www.ncbi.nlm.nih.gov/CBBresearch/Lu/Demo/tmTools/download/GNormPlus/GNormPlusJava.zip"
        script =<<-EOF
(cd $(opt_dir $name); sh Installation.sh; chmod +x Ab3P identify_abbr)
        EOF
        {:src => url, :commands => script}
      end

      CONFIG =<<-EOF
#===Annotation
#Attribution setting:
#FocusSpecies = Taxonomy ID
#       All: All species
#       9606: Human
#       4932: yeast
#       7227: Fly
#       10090: Mouse
#       10116: Rat
#       7955: Zebrafish
#       3702: Arabidopsis thaliana
#open: True
#close: False

[Focus Species]
	FocusSpecies = 9606
	FilterAntibody = False
[Dictionary & Model]
	DictionaryFolder = ./Dictionary
	GNRModel = ./Dictionary/GNR.Model
	SCModel = ./Dictionary/SimConcept.Model
	GeneIDMatch = True
	HomologeneID = False
	Normalization2Protein = False
	ShowUnNormalizedMention = False
	IgnoreNER = False
	DeleteTmp = True
EOF

      def self.process(texts)
        TmpFile.with_file do |tmpdir|
          Open.mkdir tmpdir

          Misc.in_dir tmpdir do
            Open.ln_s GNormPlus_software_path.Dictionary.find, '.'
            Open.ln_s GNormPlus_software_path["BioC.dtd"].find, '.'
            Open.ln_s GNormPlus_software_path["Ab3P"].find, '.'
            Open.ln_s GNormPlus_software_path["CRF"].find, '.'
            Open.mkdir 'input'
            Open.mkdir 'output'
            Open.mkdir 'tmp'

            texts.each do |name,text|
              text = Misc.fixutf8(text)

              text = text.gsub('|', '#').gsub("\n", " ").gsub(/\t/,' ')

              Open.write("input/#{name}.txt") do |f|
                f.puts "#{name}|a|" << text
                f.puts
              end
            end

            Open.write('config', CONFIG)
            mem = Scout::Config.get(:java_mem, :GNormPlus, :g_norm_plus, :gnormplus, :gnp, :default => "8G")
            CMD.cmd_log("java -Xmx#{mem} -Xms#{mem}  -jar '#{GNormPlus_software_path.produce.find}/GNormPlus.jar' 'input' 'output' 'config'")

            if texts.respond_to? :key_field
              key_field = texts.key_field
            else
              key_field = "ID"
            end
            tsv = TSV.setup({}, :key_field => key_field, :fields => ["Entities"], :type => :flat)
            Dir.glob("output/*.txt").each do |file|
              name = File.basename(file).sub(".txt",'')
              entities = Open.read(file).split("\n")[1..-1].collect{|l| l.gsub(':', '·').split("\t")[1..-1] * ":"}
              tsv[name] = entities
            end

            raise "GNormPlus failed: no results found" if tsv.size == 0 && texts.size > 0

            tsv
          end
        end
      end

      def self.entities(texts)
        res = {}
        process(texts).each do |name, entities|

          segments = entities.collect do |entity|
            start, eend, literal, type, code = entity.split(":")
            literal.gsub!('·',':')

            NamedEntity.setup(literal, :offset => start.to_i, :entity_type => type, :code => code)
          end

          res[name] = segments
        end
        res
      end
    end
  end
end

if __FILE__ == $0
  Log.severity = 0
  GNormPlus_software_path.produce
end
