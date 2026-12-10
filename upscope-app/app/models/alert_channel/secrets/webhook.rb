# Encrypted secret of a chat channel (spec 017): the webhook URL, which lets anyone post to the channel.
class AlertChannel::Secrets::Webhook
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :webhook_url, :string

  # Pasted URLs often carry spaces or line breaks.
  def webhook_url=(value)
    super(value.to_s.gsub(/\s+/, "").presence)
  end

  def to_h = attributes.compact
end
