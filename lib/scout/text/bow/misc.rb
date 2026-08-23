# Ported from rbbt-text 1.6.0: lib/rbbt/bow/misc.rb (plan D2 row 40,
# port-with-fixes).
#
# Fixes vs upstream (plan B15 + adopted decisions U1/U6):
# - B15: the dead `Rbbt.share.wordlists.trigger_terms.define_as_url` claim is
#   DROPPED (service long gone; nothing consumed it).
# - B15/U6: `$stopwords` is no longer READ AT REQUIRE TIME. The canonical
#   accessor is `Scout::Text.stopwords`, which lazily reads the SHIPPED asset
#   `Scout::Text.share.wordlists["stopwords"]` and memoizes the result into
#   `$stopwords` (compat global, U6). Nothing touches the filesystem until the
#   first call (locked by test: require performs no share IO). The old "Have
#   you installed the wordlists?" error path is gone — the asset ships with
#   the gem.
# - U1: `$greek` / `$inverse_greek` are derived LAZILY from the single
#   authoritative table `share/text/greek.tsv` (extended with a
#   `Transliteration` column) instead of the inline 24-entry hash:
#     * `Scout::Text::Greek.greek`         -> `$greek`           : name -> latin
#     * `Scout::Text::Greek.inverse_greek` -> `$inverse_greek`   : latin -> name,
#       FIRST-NAME-WINS ordering (see tsv header) — deterministic under U1.
#       The upstream literal-hash build silently lost eta/epsilon collisions
#       in reverse iteration order; collisions are now explicit + documented.
#   `Misc.greek_characters` (char -> name) derives from the same tsv
#   (lib/scout/text/text/misc.rb).
# - U6: `String#is_special?`, `String#downcase_first`, `String#arabic` stay
#   GLOBAL monkey patches (shipped `share/rnorm/tokens_default` + rner depend
#   on them). `CONSONANTS` stays an empty allow-list (the `wordlists/consonants`
#   asset was never shipped upstream either) — documented, optional vendoring
#   later.
#
# ScoutCoder: greek-derivation reads via `Scout::Text.share.text["greek.tsv"]`
# (bracket form, directory-chain trap avoided) and memoizes; `Path#tsv` returns
# a scout-gear TSV-backed Hash.
require 'scout/text'

module Scout
module Text

  #--- U1: greek maps derived from the single authoritative tsv ---------------
  # The tsv maps character -> [name, transliteration]. We build:
  #   greek         : name -> latin   (from the Transliteration column)
  #   inverse_greek : latin -> name   (first-name-wins on collisions)
  # Names are downcased for the keys to match the upstream hash keys (`lamda`,
  # the tsv spelling, normalizes to the upstream `lambda`; `final sigma` folds
  # into `sigma`, matching upstream which had a single `sigma` entry).
  module Greek
    def self.table
      @table ||= Scout::Text.share.text["greek.tsv"].tsv
    end

    # name -> latin transliteration; memoized into the $greek compat global.
    def self.greek
      $greek ||= table.inject({}){|acc,(char, values)|
        name, translit = Array === values ? values : [values, nil]
        key = name.downcase.sub('lamda', 'lambda').sub('final sigma', 'sigma')
        acc[key] = translit
        acc
      }
    end

    # latin -> name; FIRST-NAME-WINS: when two names transliterate to the same
    # latin string (eta/epsilon -> e, omicron/omega -> o), the name appearing
    # FIRST in the tsv wins. Deterministic under U1; memoized into
    # $inverse_greek.
    def self.inverse_greek
      $inverse_greek ||= greek.inject({}){|acc,(name, translit)|
        acc[translit] = name unless acc.include?(translit)
        acc
      }
    end
  end

  #--- B15/U6: lazy stopwords accessor -----------------------------------------
  # Memoized into the $stopwords compat global on first use.
  def self.stopwords
    $stopwords ||= Scout::Text.share.wordlists["stopwords"].read.scan(/\w+/)
  end

end
end

class String
  CONSONANTS = []

  # Uses heuristics to checks if a string seems like a special word, like a gene name.
  def is_special?
    # Only consonants
    return true if self =~ /^[bcdfghjklmnpqrstvwxz]+$/i

    # Not a word
    return false if self =~ /[^\s]\s[^\s]/;
    return false if self.length < 3;
    # Alphanumeric
    return true if self =~ /[0-9]/ &&  self =~ /[a-z]/i
    # All Caps
    return true if self =~ /[A-Z]{2,}/;
    # Caps Mix
    return true if self =~ /[a-z][A-Z]/;
    # All consonants
    return true if self =~ /^[a-z]$/i && self !~ /[aeiou]/i
    # Dashed word
    return true if self =~ /(^\w-|-\w$)/
    # To many consonants (very heuristic)
    if self =~ /([^aeiouy]{3,})/i && !CONSONANTS.include?($1.downcase)
      return true
    end

    return false
  end

  # Turns the first letter to lowercase
  def downcase_first
    return "" if self == ""
    letters = self.scan(/./)
    letters[0].downcase!
    letters.join("")
  end

  # Turns a roman number into arabic form is possible. Just simple
  # romans only...
  def arabic
    return 1 if self =~ /^I$/;
    return 2 if self =~ /^II$/;
    return 3 if self =~ /^III$/;
    return 4 if self =~ /^IV$/;
    return 5 if self =~ /^V$/;
    return 10 if self =~ /^X$/;

    return nil
  end
end
