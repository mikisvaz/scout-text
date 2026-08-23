# Ported from rbbt-text 1.6.0: lib/rbbt/text/misc.rb (plan D2 row 43,
# port-with-fixes).
#
# Fixes vs upstream (plan B3):
# - path bug: upstream `Rbbt.share.text.greek.tsv` chained THREE calls
#   (`share.text` -> `greek.tsv` directory) instead of reading the file; the
#   correct bracket form is used here (`Scout::Text.share.text["greek.tsv"]`,
#   the directory-chain trap from the ecosystem attribution). Result is now a
#   real Hash (locked by test).
# - greek data: reopened table with a `Transliteration` column (adopted
#   decision U1); this method still returns the character->name mapping.
#
# ScoutCoder: plan D1 said "reopen Scout::Misc" — VERIFIED WRONG for
# scout-essentials 1.9.0, which defines `Misc` at TOP LEVEL (lib/scout/misc.rb:
# `module Misc; end`, with Misc.digest in misc/digest.rb). Defining
# `Scout::Misc` here would CREATE a new module that lexically shadows the real
# Misc inside `module Scout::Text` and break every `Misc.digest` call. So this
# file reopens the real top-level Misc, exactly as upstream reopened the shared
# rbbt Misc. Recorded as W2 deviation d2.
module Misc
  # char -> greek letter name (first value column of the tsv). Memoized.
  # Returns a Hash (not a Path — the B3 path bug is gone); locked by test.
  def self.greek_characters
    @@greek_characters ||= Scout::Text::Greek.table.inject({}){|acc,(char, values)|
      acc[char] = Array === values ? values.first : values
      acc
    }
  end
end
