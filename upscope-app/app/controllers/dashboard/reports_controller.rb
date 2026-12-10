module Dashboard
  # Monthly reports in the browser (spec 028): full past months since the workspace was created.
  class ReportsController < BaseController
    def index
      authorize :report
      skip_policy_scope
      @months = Reports::MonthlyReport.months_for(Current.account)
    end

    def show
      authorize :report
      month = Date.strptime("#{params[:month]}-01", "%Y-%m-%d")
      raise ActiveRecord::RecordNotFound unless Reports::MonthlyReport.months_for(Current.account).include?(month)

      @report = Reports::MonthlyReport.new(Current.account, month: month)
    rescue Date::Error
      raise ActiveRecord::RecordNotFound
    end
  end
end
