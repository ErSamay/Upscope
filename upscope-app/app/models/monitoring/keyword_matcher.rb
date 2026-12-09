module Monitoring
  # Plain text search for keyword checks (spec 011). Never a regular expression.
  # Case-insensitive search uses Unicode case folding, so "STRASSE" finds "straße".
  module KeywordMatcher
    module_function

    def match?(body, keyword, case_sensitive:)
      return false if body.blank? || keyword.blank?
      return body.include?(keyword) if case_sensitive

      body.downcase(:fold).include?(keyword.downcase(:fold))
    end
  end
end
