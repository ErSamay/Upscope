class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "Upscope <no-reply@upscope.local>")
  layout "mailer"
end
