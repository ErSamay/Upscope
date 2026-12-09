module Dev
  # Form object for the UI gallery. Email is left blank so the gallery shows a field error.
  class SampleForm
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :name, :string
    attribute :email, :string
    attribute :notify, :boolean, default: false

    validates :email, presence: true
  end
end
