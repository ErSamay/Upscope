# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  # Monitor request secrets (spec 016). :secret and :passw already cover secret_settings and auth_password.
  :secret_settings, :headers, :body, :auth_password,
  # API keys (spec 030). Rails does not log the Authorization header; this filters it if sent as a param.
  :authorization
]
