# One monthly report send for a workspace (spec 028). Created before any email; the unique index stops double sends.
# == Schema Information
#
# Table name: report_deliveries
# Database name: primary
#
#  id               :bigint           not null, primary key
#  month            :date             not null
#  recipients_count :integer          default(0), not null
#  sent_at          :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#
# Indexes
#
#  index_report_deliveries_on_account_id_and_month  (account_id,month) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class ReportDelivery < ApplicationRecord
  belongs_to :account
end
