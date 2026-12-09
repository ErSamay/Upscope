# Every form_with and form_for uses UiFormBuilder (spec 001).
# UiFormBuilder is autoloaded, so it is set in to_prepare, not while the app boots.
Rails.application.config.to_prepare do
  ActionView::Base.default_form_builder = UiFormBuilder
end

# UiFormBuilder shows errors itself. Turn off the default field_with_errors wrapper.
ActiveSupport.on_load(:action_view) do
  self.field_error_proc = ->(html, _instance) { html }
end
