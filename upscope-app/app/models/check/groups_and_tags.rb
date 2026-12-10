class Check
  # Monitor groups and tags (spec 025). `tag_names = "eu, critical"` replaces the monitor's tags after save, creating
  # tags in the account as needed (Checks::AssignTags). At most 10 tags per monitor.
  module GroupsAndTags
    extend ActiveSupport::Concern

    MAX_TAGS = 10

    included do
      belongs_to :check_group, optional: true
      has_many :taggings, dependent: :delete_all
      has_many :tags, through: :taggings

      validate :check_group_in_account
      validate :tag_names_valid, if: -> { @tag_names }
      after_save :save_tag_names, if: -> { @tag_names }
    end

    def tag_names
      @tag_names&.join(", ") || tags.map(&:name).sort.join(", ")
    end

    def tag_names=(value)
      @tag_names = self.class.split_tag_names(value)
    end

    class_methods do
      def split_tag_names(value)
        Array(value).join(",").split(",").map { Tag.normalize_value_for(:name, it) }.compact_blank.uniq
      end
    end

    private

    def check_group_in_account
      errors.add(:check_group, :invalid) if check_group && check_group.account_id != account_id
    end

    def tag_names_valid
      errors.add(:tag_names, :too_many, count: MAX_TAGS) if @tag_names.size > MAX_TAGS
      bad = @tag_names.find { it.length > Tag::NAME_MAX || !it.match?(Tag::NAME_FORMAT) }
      errors.add(:tag_names, :invalid_name, name: bad) if bad
    end

    def save_tag_names
      Checks::AssignTags.new(account: account, checks: [ self ], names: @tag_names, replace: true).call
      @tag_names = nil
      tags.reset
    end
  end
end
