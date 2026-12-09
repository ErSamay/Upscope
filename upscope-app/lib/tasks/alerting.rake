namespace :alerting do
  desc "Create the email alert channel of every membership that has none (spec 007). Safe to run again."
  task backfill_email_channels: :environment do
    created = 0
    Membership.includes(:user, :email_alert_channel).find_each do |membership|
      had_channel = membership.email_alert_channel.present?
      Alerting::EnsureEmailChannel.new(membership).call
      created += 1 unless had_channel
    end
    puts "Created #{created} email alert channels."
  end
end
