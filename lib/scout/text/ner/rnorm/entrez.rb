# NEW (plan D4 / adopted decision U2): optional entrez adapter.
#
# rnorm core (scout/text/ner/rnorm.rb) keeps a nil-default resolver in
# `Scout::Text::Entrez` and skips disambiguation when none is registered.
# This file registers the rbbt-sources Entrez implementation into that
# registry. It is NOT required from the main scout/text.rb chain — users who
# want entrez disambiguation opt in explicitly:
#
#   require 'scout/text/ner/rnorm/entrez'   # needs the rbbt-sources gem
#
# If rbbt-sources is absent this file is a no-op (rescue LoadError), so it is
# also safe to require blindly. This is the ONE sanctioned `require 'rbbt...'`
# in the codebase outside the quarantined W8 pubmed adapter.
# The registry lives in the rnorm core; require it first so reopening keeps
# the class-level accessors.
require 'scout/text/ner/rnorm'

begin
  require 'rbbt/sources/entrez'

  module Scout
    module Text
      module Entrez
        resolver = Object.new
        resolver.instance_variable_set(:@entrez, ::Entrez)

        def resolver.get_gene(genes)
          @entrez.get_gene(genes)
        end

        def resolver.gene_text_similarity(gene, text)
          @entrez.gene_text_similarity(gene, text)
        end

        Scout::Text::Entrez.resolver = resolver
      end
    end
  end
rescue LoadError
  # rbbt-sources not installed: registry stays empty; rnorm skips entrez
  # disambiguation (see Normalizer#entrez_score).
end
