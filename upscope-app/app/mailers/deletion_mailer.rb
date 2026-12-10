# The confirmation email before a user or a workspace is deleted (spec 027). The token arrives sealed.
class DeletionMailer < ApplicationMailer
  def confirm(request, sealed_token)
    @request = request
    @account = request.account
    @confirm_url = account_deletion_url(DeletionRequest.unseal(sealed_token))
    subject = @account ? t(".subject_workspace", account: @account.name) : t(".subject_user")
    mail(to: request.user.email, subject: subject)
  end
end
