module SlaHelper
  # "November 2026", "Q3 2026" or "2026" for a policy period (spec 029).
  def sla_period_label(policy, period)
    start = period.begin
    case policy.period
    when "monthly" then l(start.to_date, format: :month_year)
    when "quarterly" then "Q#{((start.month - 1) / 3) + 1} #{start.year}"
    else start.year.to_s
    end
  end
end
