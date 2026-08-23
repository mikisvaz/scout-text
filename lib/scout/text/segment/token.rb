# Ported from rbbt-text 1.6.0: lib/rbbt/segment/token.rb (plan D2 row 4, action: port).
#
# Changes vs upstream: none besides namespacing + requires. The default split regex
# `/\\s|(\(|\)|[-.\"':,])/` is KEPT VERBATIM — note the semicolon `;` is NOT in the
# bracket class, so it rides along with the surrounding token (deliberate upstream
# quirk, plan §2; locked by test/unit/scout/text/segment/test_token.rb).
require 'scout/text/segment'

module Scout
module Text

module Token
  extend Entity
  include Segment

  self.annotation :original

  def self.tokenize(text, split_at = /\s|(\(|\)|[-.\"':,])/, start = 0)

    tokens = []
    while matchdata = text.match(split_at)
      tokens << Token.setup(matchdata.pre_match, :offset => start) unless matchdata.pre_match.empty?
      tokens << Token.setup(matchdata.captures.first, :offset => start + matchdata.begin(1)) if matchdata.captures.any? and not matchdata.captures.first.empty?
      start += matchdata.end(0)
      text = matchdata.post_match
    end

    tokens << Token.setup(text, :offset => start) unless text.empty?

    tokens
  end
end

end
end
