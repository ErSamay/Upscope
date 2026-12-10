# One monitor on a status page, with its position and optional public name (spec 021).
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
class StatusPageCheck < ApplicationRecord
  belongs_to :status_page
  belongs_to :check

  normalizes :display_name, with: ->(value) { value.strip.presence }

  validates :display_name, length: { maximum: 100 }
  validates :check_id, uniqueness: { scope: :status_page_id }

  def public_name
    display_name.presence || check.name
  end
end
