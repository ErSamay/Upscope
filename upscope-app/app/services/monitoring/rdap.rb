module Monitoring
  module Rdap
    # RDAP lookups (spec 015). Errors: Unsupported: the TLD has no RDAP server. NotFound: the registry answered 404.
    class Error < StandardError; end
    class Unsupported < Error; end
    class NotFound < Error; end
    class LookupError < Error; end
  end
end
