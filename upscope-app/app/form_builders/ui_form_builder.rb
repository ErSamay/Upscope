# Default form builder (spec 001). Wraps fields with a label, an optional hint and the first error.
# Pass `wrapper: false` to get the plain Rails field, and `label: "Text"` to replace the label text.
class UiFormBuilder < ActionView::Helpers::FormBuilder
  INPUT = "block w-full rounded-lg border bg-surface-raised px-3 py-2 text-sm text-fg " \
          "placeholder:text-fg-muted focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
  INPUT_VALID = "border-line"
  INPUT_INVALID = "border-down"
  LABEL = "block text-sm font-medium text-fg"
  HINT = "text-xs text-fg-muted"
  ERROR = "text-xs text-down"
  CHECK_BOX = "size-4 rounded border-line bg-surface-raised accent-primary " \
              "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
  SWITCH_TRACK = "relative mt-0.5 inline-flex h-5 w-9 shrink-0 rounded-full bg-line transition-colors " \
                 "peer-checked:bg-primary peer-focus-visible:ring-2 peer-focus-visible:ring-primary " \
                 "after:absolute after:left-0.5 after:top-0.5 after:size-4 after:rounded-full after:bg-fg " \
                 "after:transition-transform peer-checked:after:translate-x-4"

  %i[text_field email_field password_field url_field number_field text_area].each do |field|
    define_method(field) do |attribute, options = {}|
      options = options.dup
      return super(attribute, options) if options.delete(:wrapper) == false

      hint = options.delete(:hint)
      text = options.delete(:label)
      wrap(attribute, hint, text) { super(attribute, input_options(attribute, options, hint)) }
    end
  end

  def select(attribute, choices = nil, options = {}, html_options = {}, &block)
    options = options.dup
    return super if options.delete(:wrapper) == false

    hint = options.delete(:hint)
    text = options.delete(:label)
    wrap(attribute, hint, text) { super(attribute, choices, options, input_options(attribute, html_options, hint), &block) }
  end

  def check_box(attribute, options = {}, checked_value = "1", unchecked_value = "0")
    options = options.dup
    return super if options.delete(:wrapper) == false

    hint = options.delete(:hint)
    text = options.delete(:label)
    box = super(attribute, choice_options(attribute, options, hint, CHECK_BOX), checked_value, unchecked_value)
    choice_row(attribute, box, label(attribute, text, class: LABEL), hint)
  end

  # disabled: true shows a gated control greyed out (spec 031); the browser then does not send it.
  def toggle(attribute, label:, hint: nil, disabled: false)
    box = @template.check_box(@object_name, attribute,
                              objectify_options(choice_options(attribute, { role: "switch", disabled: disabled }, hint, "peer sr-only")))
    text = @template.tag.span(label, class: LABEL)
    choice_row(attribute, @template.safe_join([ box, @template.tag.span(class: SWITCH_TRACK) ]), text, hint, tag: :label)
  end

  # Radio buttons in a fieldset. choices is [[label, value], ...].
  def radio_group(attribute, choices, label:, hint: nil)
    radios = choices.map do |text, value|
      button = @template.radio_button(@object_name, attribute, value,
                                      objectify_options(choice_options(attribute, {}, hint, CHECK_BOX)))
      @template.tag.label(@template.safe_join([ button, @template.tag.span(text) ]), class: "flex items-center gap-3 text-sm text-fg")
    end
    legend = @template.tag.legend(label, class: LABEL)
    @template.tag.fieldset(@template.safe_join([ legend, *radios, hint_tag(attribute, hint), error_tag(attribute) ].compact),
                           class: "space-y-2")
  end

  def submit(value = nil, variant: :primary, **options)
    classes = [ Ui::ButtonComponent.classes(variant:, size: :md), options.delete(:class) ].compact.join(" ")
    super(value, options.merge(class: classes))
  end

  private

  def wrap(attribute, hint, text = nil)
    @template.tag.div(class: "space-y-1.5") do
      @template.safe_join([ label(attribute, text, class: LABEL), yield, hint_tag(attribute, hint), error_tag(attribute) ].compact)
    end
  end

  def choice_row(attribute, control, text, hint, tag: :div)
    details = @template.tag.span(class: "flex flex-col gap-0.5") do
      @template.safe_join([ text, hint_tag(attribute, hint), error_tag(attribute) ].compact)
    end
    @template.content_tag(tag, @template.safe_join([ control, details ]), class: "flex items-start gap-3")
  end

  def input_options(attribute, options, hint)
    state = error_for(attribute) ? INPUT_INVALID : INPUT_VALID
    options.merge(class: [ INPUT, state, options[:class] ].compact.join(" "), **aria_options(attribute, hint))
  end

  def choice_options(attribute, options, hint, base_class)
    options.merge(class: [ base_class, options[:class] ].compact.join(" "), **aria_options(attribute, hint))
  end

  def aria_options(attribute, hint)
    described_by = [ (field_id(attribute, :hint) if hint), (field_id(attribute, :error) if error_for(attribute)) ]
    aria = { describedby: described_by.compact.join(" ").presence }
    aria[:invalid] = "true" if error_for(attribute)
    { aria: aria.compact }
  end

  def hint_tag(attribute, hint)
    @template.tag.p(hint, id: field_id(attribute, :hint), class: HINT) if hint
  end

  def error_tag(attribute)
    message = error_for(attribute)
    @template.tag.p(message, id: field_id(attribute, :error), class: ERROR) if message
  end

  # Fields for a check's settings and secrets (f.fields_for :settings, :secret) read their errors from the parent
  # as "settings.<attribute>" (spec 011) and "secret.<attribute>" (spec 016).
  def error_for(attribute)
    parent = options[:parent_builder]&.object
    return parent.errors[:"#{nested_prefix}.#{attribute}"].first if nested_prefix && parent.respond_to?(:errors)

    @object.errors[attribute].first if @object.respond_to?(:errors)
  end

  def nested_prefix
    @object_name.to_s[/\[(settings|secret)\]\z/, 1]
  end
end
