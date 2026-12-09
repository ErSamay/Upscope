require "open3"

module Monitoring
  module Ping
    # Runs a command with a hard timeout (spec 012). No shell and no Timeout.timeout.
    # Returns { exit_status:, output:, elapsed_ms: }, or :timeout when the process was killed.
    # Errno::ENOENT (no such binary) is raised: that is a server setup bug.
    class Runner
      GRACE_SECONDS = 2
      MAX_OUTPUT = 4096

      def call(argv, timeout:)
        started = monotonic_now
        Open3.popen2e(*argv) do |stdin, output, wait_thread|
          stdin.close
          reader = Thread.new { read_capped(output) }
          return kill(wait_thread, reader) unless wait_thread.join(timeout + GRACE_SECONDS)

          { exit_status: wait_thread.value.exitstatus, output: reader.value, elapsed_ms: ((monotonic_now - started) * 1000).round }
        end
      end

      private

      def kill(wait_thread, reader)
        Process.kill("KILL", wait_thread.pid)
      rescue Errno::ESRCH
        nil # already gone
      ensure
        wait_thread.join
        reader.join(1)
        return :timeout # rubocop:disable Lint/EnsureReturn
      end

      def read_capped(io)
        buffer = +""
        while (chunk = io.readpartial(1024))
          buffer << chunk.byteslice(0, MAX_OUTPUT - buffer.bytesize) if buffer.bytesize < MAX_OUTPUT
        end
      rescue EOFError, IOError
        buffer
      end

      def monotonic_now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
