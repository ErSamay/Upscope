# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  name                     :string           not null
#  storm_protection_enabled :boolean          default(FALSE), not null
#  storm_threshold_type     :string           default("count"), not null
#  storm_threshold_value    :integer          default(5), not null
#  storm_window_seconds     :integer          default(300), not null
#  timezone                 :string           default("Etc/UTC"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
FactoryBot.define do
  factory :account do
    name { "Acme's workspace" }
    timezone { "Etc/UTC" }
  end
end
