# Routes for a customer's own status page domain (spec 022). Our own hosts and IP addresses never match,
# and never cost a query. Other hosts match only when a page has verified that domain.
# except_prefix: paths that never match, even on a custom domain (Active Storage files for logos).
class CustomDomainConstraint
  def initialize(except_prefix: nil)
    @except_prefix = except_prefix
  end

  def matches?(request)
    return false if @except_prefix && request.path.start_with?(@except_prefix)

    StatusPage.for_host(request.host).present?
  end
end
