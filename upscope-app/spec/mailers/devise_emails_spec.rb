require "rails_helper"

RSpec.describe "Devise emails" do
  let(:user) { create(:user, :unconfirmed, name: "Jane") }
  let(:sender) { Mail::Address.new(ENV.fetch("MAILER_FROM", "Upscope <no-reply@upscope.local>")).address }

  {
    confirmation_instructions: [ "Confirm your Upscope account", "Confirm my account", "/confirmation?confirmation_token=abc" ],
    reset_password_instructions: [ "Reset your Upscope password", "Reset password", "/password/edit?reset_password_token=abc" ],
    unlock_instructions: [ "Unlock your Upscope account", "Unlock my account", "/unlock?unlock_token=abc" ]
  }.each do |email, (subject, button, path)|
    it "sends #{email} with its subject, sender and link" do
      mail = Devise.mailer.public_send(email, user, "abc")

      expect(mail.subject).to eq(subject)
      expect(mail.from).to eq([ sender ])
      expect(mail.to).to eq([ user.email ])
      expect(mail.body.encoded).to include(button, path, "Hi Jane,")
    end
  end

  it "sends email_changed" do
    mail = Devise.mailer.email_changed(user)

    expect(mail.subject).to eq("Your Upscope email was changed")
    expect(mail.from).to eq([ sender ])
  end

  it "sends password_change" do
    mail = Devise.mailer.password_change(user)

    expect(mail.subject).to eq("Your Upscope password was changed")
    expect(mail.from).to eq([ sender ])
  end
end
