module Dashboard
  module Checks
    # Monitor tags (spec 025): list, rename, recolor, delete. Tags are created from the monitor form and bulk tagging.
    class TagsController < BaseController
      before_action :set_tag, only: %i[update destroy]

      def index
        authorize Tag
        @tags = policy_scope(Tag).ordered.to_a
        @counts = Tagging.where(tag_id: @tags.map(&:id)).group(:tag_id).count
      end

      def update
        if @tag.update(params.expect(tag: %i[name color]))
          redirect_to checks_tags_path, notice: t(".success"), status: :see_other
        else
          redirect_to checks_tags_path, alert: @tag.errors.full_messages.to_sentence, status: :see_other
        end
      end

      def destroy
        @tag.destroy!
        redirect_to checks_tags_path, notice: t(".success"), status: :see_other
      end

      private

      def set_tag
        @tag = authorize Current.account.tags.find(params[:id])
      end
    end
  end
end
