module Checks
  # Monitors per status for one account, with every status present (spec 010). One query.
  class StatusCountsQuery
    def call(account)
      Check.statuses.keys.index_with(0).merge(account.checks.group(:status).count)
    end
  end
end
