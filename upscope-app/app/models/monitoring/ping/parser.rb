module Monitoring
  module Ping
    # Reads the round trip time from ping output (spec 012). Pure.
    module Parser
      TIME = /time([=<])\s*(\d+(?:\.\d+)?)\s*ms/

      module_function

      # Integer milliseconds, rounded, or nil. "time<1 ms" counts as 1.
      def round_trip_ms(output)
        match = output.to_s.match(TIME)
        return nil unless match

        match[1] == "<" ? match[2].to_f.ceil : match[2].to_f.round
      end
    end
  end
end
