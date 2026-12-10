module Checks
  # Puts tags on monitors (spec 025), creating missing tags in the account. One insert_all for the taggings.
  # replace: true makes the names the monitors' only tags (the form); false adds them (bulk tagging), skipping
  # monitors that would go over Check::GroupsAndTags::MAX_TAGS. Returns the number of monitors that got a new tag.
  class AssignTags
    def initialize(account:, checks:, names:, replace:)
      @account = account
      @checks = checks
      @names = Check.split_tag_names(names)
      @replace = replace
    end

    def call
      ids = @checks.map(&:id)
      return 0 if ids.empty?

      tags = @names.map { |name| find_or_create(name) }
      Tagging.where(check_id: ids).where.not(tag_id: tags.map(&:id)).delete_all if @replace
      return 0 if tags.empty?

      rows = target_ids(ids, tags).product(tags.map(&:id)).map { |check_id, tag_id| { check_id: check_id, tag_id: tag_id } }
      return 0 if rows.empty?

      Tagging.insert_all(rows, unique_by: %i[tag_id check_id], returning: %i[check_id]).rows.flatten.uniq.size
    end

    private

    def find_or_create(name)
      @account.tags.find_or_create_by!(name: name)
    rescue ActiveRecord::RecordNotUnique
      @account.tags.find_by!(name: name)
    end

    # Bulk adding skips monitors that would go over the limit.
    def target_ids(ids, tags)
      return ids if @replace

      counts = Tagging.where(check_id: ids).group(:check_id).count
      have = Tagging.where(check_id: ids, tag_id: tags.map(&:id)).pluck(:check_id, :tag_id).group_by(&:first)
      ids.select { |id| counts.fetch(id, 0) + (tags.size - have.fetch(id, []).size) <= Check::GroupsAndTags::MAX_TAGS }
    end
  end
end
