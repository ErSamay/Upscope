module Monitoring
  module Ping
    # The ping argument array for one packet to one IP (spec 012). Never a shell string.
    # ip is the IPAddr from Monitoring::TargetGuard, never the user's text.
    class Command
      def initialize(ip, timeout:, darwin: RUBY_PLATFORM.include?("darwin"))
        @ip = ip
        @timeout = Integer(timeout)
        @darwin = darwin
      end

      def argv
        address = @ip.to_s
        if @darwin
          # macOS ping6 has no reply timeout flag. The runner's timeout covers it.
          @ip.ipv6? ? [ "ping6", "-n", "-c", "1", address ] : [ "ping", "-n", "-c", "1", "-W", (@timeout * 1000).to_s, address ]
        else
          [ "ping", *("-6" if @ip.ipv6?), "-n", "-c", "1", "-W", @timeout.to_s, address ]
        end
      end
    end
  end
end
