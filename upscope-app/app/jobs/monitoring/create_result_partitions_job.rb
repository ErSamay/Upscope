module Monitoring
  # Daily (config/recurring.yml). Keeps 3 months of check_results partitions ready.
  class CreateResultPartitionsJob < ApplicationJob
    queue_as :maintenance

    def perform
      Monitoring::CreateResultPartitions.new.call
    end
  end
end
