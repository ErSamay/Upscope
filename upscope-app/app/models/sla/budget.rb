module Sla
  # Downtime budget of one monitor (spec 029): (1 - target / 100) of the monitored seconds so far.
  # Remaining can go negative (over budget).
  Budget = Data.define(:target, :monitored_seconds, :used_seconds) do
    def total_seconds
      ((1 - (target.to_f / 100)) * monitored_seconds).round
    end

    def remaining_seconds
      total_seconds - used_seconds
    end

    def over?
      remaining_seconds.negative?
    end

    # 0..1 for the bar; full when over budget or when there is no budget yet.
    def used_ratio
      return used_seconds.positive? ? 1.0 : 0.0 if total_seconds.zero?

      [ used_seconds.to_f / total_seconds, 1.0 ].min
    end
  end
end
