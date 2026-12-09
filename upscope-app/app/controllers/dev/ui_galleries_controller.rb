module Dev
  # Shows every UI component in every variant. Development and test only (spec 001).
  class UiGalleriesController < ApplicationController
    def show
      raise ActionController::RoutingError, "Not Found" unless Rails.env.local?

      flash.now[:notice] = "Monitor created. Sample notice message."
      flash.now[:alert] = "Something went wrong. Sample alert message."
      @sample_form = Dev::SampleForm.new(name: "Jane Doe", notify: true)
      @sample_form.validate
    end
  end
end
