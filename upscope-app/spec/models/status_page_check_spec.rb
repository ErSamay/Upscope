require "rails_helper"

# == Schema Information
#
# Table name: status_page_checks
# Database name: primary
#
#  id             :bigint           not null, primary key
#  display_name   :string(100)
#  position       :integer          default(0), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  check_id       :bigint           not null
#  status_page_id :bigint           not null
#
# Indexes
#
#  index_status_page_checks_on_check_id                     (check_id)
#  index_status_page_checks_on_status_page_id_and_check_id  (status_page_id,check_id) UNIQUE
#  index_status_page_checks_on_status_page_id_and_position  (status_page_id,position)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#  fk_rails_...  (status_page_id => status_pages.id) ON DELETE => cascade
#
RSpec.describe StatusPageCheck do
  it "uses the display name, or the monitor name when blank" do
    row = build(:status_page_check, display_name: "  ", check: build(:check, name: "api.acme.com"))

    expect(row.tap(&:valid?).public_name).to eq("api.acme.com")
    row.display_name = "API"
    expect(row.public_name).to eq("API")
  end
end
