namespace :reports do
  # Spec 028: gives users created before the monthly reports their unsubscribe token. Run once, by hand.
  desc "Fill report_unsubscribe_token for users that have none"
  task backfill_tokens: :environment do
    count = 0
    User.where(report_unsubscribe_token: nil).find_each do |user|
      user.regenerate_report_unsubscribe_token
      count += 1
    end
    puts "Filled #{count} tokens."
  end
end
