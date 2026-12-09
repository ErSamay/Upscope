module Ui
  # Inlines a trusted SVG from app/assets/images/icons/. Never pass a user value as the name.
  class IconComponent < ViewComponent::Base
    ICON_DIR = Rails.root.join("app/assets/images/icons")
    NAME_FORMAT = /\A[a-z0-9-]+\z/
    CACHE = Concurrent::Map.new

    def self.svg_for(name)
      CACHE.compute_if_absent(name) do
        path = ICON_DIR.join("#{name}.svg")
        raise ArgumentError, "Unknown icon: #{name}" unless name.match?(NAME_FORMAT) && path.file?

        path.read.sub(/\s*aria-hidden="true"/, "").sub(/\s*data-slot="icon"/, "")
      end
    end

    def initialize(name:, size: 20, class_name: nil)
      @name = name.to_s
      @size = Integer(size)
      @class_name = class_name
      self.class.svg_for(@name)
    end

    def call
      attributes = tag.attributes(width: @size, height: @size, class: @class_name, "aria-hidden": "true")
      self.class.svg_for(@name).sub("<svg ", "<svg #{attributes} ").html_safe # rubocop:disable Rails/OutputSafety
    end
  end
end
