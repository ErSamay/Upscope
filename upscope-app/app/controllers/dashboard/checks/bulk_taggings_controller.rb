module Dashboard
  module Checks
    # "Add tag" for many monitors (spec 025). Creates the tag if needed. Monitors already at 10 tags are skipped.
    class BulkTaggingsController < BaseController
      include BulkSelection

      def create
        authorize Check, :update?
        name = Tag.normalize_value_for(:name, params[:tag_name].to_s)
        tag = Current.account.tags.new(name: name)
        unless tag.valid? || tag.errors.details[:name].all? { it[:error] == :taken }
          return redirect_to(return_to_path, alert: t(".invalid", error: tag.errors.full_messages_for(:name).first), status: :see_other)
        end

        with_selected_checks(:update?) do |checks|
          count = ::Checks::AssignTags.new(account: Current.account, checks: checks, names: [ name ], replace: false).call
          redirect_to return_to_path, notice: t(".success", count: count, tag: name), status: :see_other
        end
      end
    end
  end
end
