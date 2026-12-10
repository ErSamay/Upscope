require "rails_helper"

# == Schema Information
#
# Table name: taggings
# Database name: primary
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  check_id   :bigint           not null
#  tag_id     :bigint           not null
#
# Indexes
#
#  index_taggings_on_check_id             (check_id)
#  index_taggings_on_tag_id_and_check_id  (tag_id,check_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#  fk_rails_...  (tag_id => tags.id) ON DELETE => cascade
#
RSpec.describe Tagging do
  it "is one per tag and monitor" do
    tagging = create(:tagging)

    expect { described_class.create!(tag: tagging.tag, check: tagging.check) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes away with the monitor" do
    tagging = create(:tagging)

    expect { Monitoring::DestroyCheck.new(tagging.check).call }.to change(described_class, :count).by(-1)
  end
end
