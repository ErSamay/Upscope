module Alerting
  # The logo of a channel kind (spec 017): a provider mark from app/assets/images/providers/, or an icon for email.
  class ChannelIconComponent < ViewComponent::Base
    PROVIDER_DIR = Rails.root.join("app/assets/images/providers")
    CACHE = Concurrent::Map.new

    def self.svg_for(name)
      CACHE.compute_if_absent(name) do
        path = PROVIDER_DIR.join("#{name}.svg")
        raise ArgumentError, "Unknown provider logo: #{name}" unless name.match?(Ui::IconComponent::NAME_FORMAT) && path.file?

        path.read
      end
    end

    def initialize(kind:, size: 20, class_name: "text-fg")
      @type = ChannelTypes.find!(kind)
      @size = Integer(size)
      @class_name = class_name
    end

    def call
      # Email and webhook use the app's icons, providers their marks.
      unless PROVIDER_DIR.join("#{@type.icon}.svg").file?
        return render(Ui::IconComponent.new(name: @type.icon, size: @size, class_name: @class_name))
      end

      attributes = tag.attributes(width: @size, height: @size, class: @class_name, "aria-hidden": "true")
      # Trusted files from the repository, never user input.
      self.class.svg_for(@type.icon).sub("<svg", "<svg #{attributes}").html_safe # rubocop:disable Rails/OutputSafety
    end
  end
end
