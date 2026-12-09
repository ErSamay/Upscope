require "rails_helper"

RSpec.describe "Dev UI gallery", type: :request do
  it "shows every component" do
    get "/dev/ui"

    expect(response).to have_http_status(:ok)
    %w[
      Ui::ButtonComponent Ui::IconComponent Ui::BadgeComponent Ui::StatusDotComponent Ui::CardComponent
      Ui::FlashComponent Ui::EmptyStateComponent Ui::ModalComponent Ui::DropdownComponent
      Ui::DropdownItemComponent UiFormBuilder
    ].each do |name|
      expect(response.body).to include(name)
    end
  end

  it "sets the page title" do
    get "/dev/ui"

    expect(response.body).to include("<title>UI gallery · Upscope</title>")
  end

  it "is not routed in production" do
    allow(Rails.env).to receive(:local?).and_return(false)
    Rails.application.reload_routes!

    expect { Rails.application.routes.recognize_path("/dev/ui") }.to raise_error(ActionController::RoutingError)
  ensure
    allow(Rails.env).to receive(:local?).and_call_original
    Rails.application.reload_routes!
  end
end
