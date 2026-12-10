require "rails_helper"

RSpec.describe DeletionMailer do
  it "sends the link for a user and for a workspace" do
    request = create(:deletion_request, raw_token: "tok-9")
    mail = described_class.confirm(request, DeletionRequest.seal("tok-9"))
    expect(mail.subject).to eq("Confirm deleting your Upscope user")
    expect(mail.text_part.body.to_s).to include("/account_deletion/tok-9")

    request = create(:deletion_request, account: create(:account, name: "Acme"))
    expect(described_class.confirm(request, DeletionRequest.seal("x")).subject).to eq("Confirm deleting the workspace Acme")
  end
end
