module Ui
  # Native <dialog>. Open it from any element with
  # data-action="ui--modal#open" and data-ui--modal-id-param="<id>".
  # The ui--modal controller sits on <body> in the layout, so the trigger can be anywhere on the page.
  class ModalComponent < ViewComponent::Base
    renders_one :body
    renders_one :footer

    def initialize(id:, title:)
      @id = id
      @title = title
    end

    private

    def title_id
      "#{@id}-title"
    end
  end
end
