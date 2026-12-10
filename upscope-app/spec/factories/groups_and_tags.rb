FactoryBot.define do
  factory :check_group do
    account
    sequence(:name) { |n| "Group #{n}" }
  end

  factory :tag do
    account
    sequence(:name) { |n| "tag-#{n}" }
  end

  factory :tagging do
    tag
    check { association :check, account: tag.account }
  end
end
