module Dashboard
  module Checks
    # Where pause and bulk actions send the user back to (spec 009). Only relative paths under /monitors,
    # so the list keeps its filters and no open redirect is possible.
    module ReturnTo
      private

      def return_to_path
        value = params[:return_to].to_s
        uri = URI.parse(value)
        return value if uri.scheme.nil? && uri.host.nil? && uri.path.match?(%r{\A/monitors(/|\z)}) && !value.start_with?("//")

        checks_path
      rescue URI::InvalidURIError
        checks_path
      end
    end
  end
end
