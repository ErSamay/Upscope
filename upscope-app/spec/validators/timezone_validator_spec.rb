require "rails_helper"

RSpec.describe TimezoneValidator do
  let(:model_class) do
    Class.new do
      include ActiveModel::Model
      attr_accessor :timezone
      validates :timezone, timezone: true

      def self.name = "TimezoneHolder"
    end
  end

  %w[Etc/UTC Asia/Kolkata America/New_York Europe/London].each do |name|
    it "accepts #{name}" do
      expect(model_class.new(timezone: name)).to be_valid
    end
  end

  [ "Mars/Base", "junk", "", nil ].each do |value|
    it "rejects #{value.inspect}" do
      record = model_class.new(timezone: value)
      expect(record).not_to be_valid
      expect(record.errors[:timezone]).to include("is invalid")
    end
  end
end
