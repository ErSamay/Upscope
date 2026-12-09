# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  timezone   :string           default("Etc/UTC"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
FactoryBot.define do
  factory :account do
    name { "Acme's workspace" }
    timezone { "Etc/UTC" }
  end
end
