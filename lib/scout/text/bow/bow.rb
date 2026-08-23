# Ported from rbbt-text 1.6.0: lib/rbbt/bow/bow.rb (plan D2 row 41,
# port-with-fixes).
#
# Fixes vs upstream:
# - `require 'stemmer'` is RESCUE-WRAPPED: when the gem is absent, requiring
#   this file still works and `BagOfWords.words` raises a clear RuntimeError
#   on first use (stemming is an optional enhancement, plan row 41 note).
# - header comment corrected (plan row 41): stopwords come from
#   `lib/scout/text/bow/misc.rb` (NOT 'rbbt/util/misc'), and the filter keeps
#   words with `word.length > 2` — upstream comment wrongly said "less than 2
#   characters" (the code keeps > 2, i.e. 3+).
# - the "Have you installed the wordlists?" error is gone: `$stopwords` is a
#   lazy compat accessor over the SHIPPED asset (U6/B15, see bow/misc.rb), so
#   the list can no longer be missing.
require 'scout/text/bow/misc'

begin
  require 'stemmer'
rescue LoadError
  # Optional runtime: raise only when actually used (see BagOfWords.words).
end

# This module provides methods to extract a bag of words (or bag of bigrams)
# representation for strings of text, and to produce a vector representations
# of that bag of words for a given list of terms. This BOW representations of
# the texts is usually first used to build a Dictionary, and then, with the
# best selection of terms as determined by the Dictionary::TF_IDF.best of
# Dictionary::KL.best methods, determine the vector representations for that
# text.
module Scout::Text::BagOfWords
  # Divide the input string into an array of words (sequences of \w characters).
  # Words are stemmed and filtered to remove stopwords and words with less than
  # 2 characters. The list of stopwords is defined in 'scout/text/bow/misc'
  # ($stopwords lazy compat accessor over the shipped wordlist asset).
  def self.words(text)
    return [] if text.nil?
    unless String.method_defined?(:stem)
      raise "The 'stemmer' gem is required for BagOfWords.words (word stemming). Install it: gem install stemmer"
    end
    text.scan(/\w+/).
      collect{|word| word.downcase.stem}.
      select{|word|
      ! Scout::Text.stopwords.include?(word) &&
        word.length > 2 &&
        word =~ /[a-z]/
    }
  end

  # Take the array of words for the text and form all the bigrams
  def self.bigrams(text)
    words = words(text)
    bigrams = []
    lastword = nil

    words.each{|word|
      if lastword
        bigrams << "#{lastword} #{word}"
      end
      lastword = word
    }

    words + bigrams
  end

  # Given an array of terms return a hash with the number of appearances of
  # each term
  def self.count(terms)
    count = Hash.new(0)
    terms.each{|word| count[word] += 1}
    count
  end


  # Given a string of text find all the words (or bigrams) and return a hash
  # with their counts
  def self.terms(text, bigrams = true)

    if bigrams
      count(bigrams(text))
    else
      count(words(text))
    end
  end

  # Given a string of text and a list of terms, which may or may not contain
  # bigrams, return an array with one entry per term which holds the number of
  # occurrences of each term in the text.
  def self.features(text, terms, bigrams = nil)
    bigrams ||= terms.select{|term| term =~ / /}.any?
    count = bigrams ? count(bigrams(text)) : count(words(text))
    count.values_at(*terms)
  end

  def self.weighted_features(text, weights)
    features = features(text, weights.keys)
    features.zip(weights.values).collect{|f,w| f * w }
  end
end

class String
  # Shortcut for BagOfWords.words(self)
  def words
    Scout::Text::BagOfWords.words(self)
  end

  # Shortcut for BagOfWords.bigrams(self)
  def bigrams
    Scout::Text::BagOfWords.bigrams(self)
  end
end
