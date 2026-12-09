require "rails_helper"

RSpec.describe UiFormBuilder, type: :helper do
  let(:form_object) { Dev::SampleForm.new(name: "Jane") }

  def build_form(&block)
    Capybara.string(helper.form_with(model: form_object, scope: :sample_form, url: "/sample", &block))
  end

  it "is the default form builder" do
    expect(ActionView::Base.default_form_builder).to eq(described_class)
  end

  it "renders a label, input and hint" do
    html = build_form { |form| form.text_field(:name, hint: "Your full name") }

    expect(html).to have_css("label[for='sample_form_name']", text: "Name")
    expect(html).to have_css("input#sample_form_name.border-line[aria-describedby='sample_form_name_hint']")
    expect(html).to have_css("p#sample_form_name_hint", text: "Your full name")
    expect(html).to have_no_css("[aria-invalid]")
  end

  it "renders the first error with aria attributes" do
    form_object.validate

    html = build_form { |form| form.email_field(:email) }

    expect(html).to have_css("input#sample_form_email.border-down[aria-invalid='true'][aria-describedby='sample_form_email_error']")
    expect(html).to have_css("p#sample_form_email_error", text: "can't be blank")
    expect(html).to have_no_css(".field_with_errors")
  end

  it "renders the plain Rails field with wrapper: false" do
    form_object.validate

    html = build_form { |form| form.email_field(:email, wrapper: false) }

    expect(html).to have_css("input#sample_form_email")
    expect(html).to have_no_css("label")
    expect(html).to have_no_css("p")
    expect(html).to have_no_css("input[wrapper]")
  end

  it "wraps a select" do
    html = build_form { |form| form.select(:name, %w[Jane John], hint: "Pick one") }

    expect(html).to have_css("label[for='sample_form_name']")
    expect(html).to have_css("select#sample_form_name.border-line option", text: "John")
    expect(html).to have_css("p#sample_form_name_hint", text: "Pick one")
  end

  it "renders a toggle as a switch" do
    html = build_form { |form| form.toggle(:notify, label: "Send alerts", hint: "By email") }

    expect(html).to have_css("label input[type='checkbox'][role='switch'][aria-describedby='sample_form_notify_hint']")
    expect(html).to have_css("input[type='hidden'][name='sample_form[notify]'][value='0']", visible: :all)
    expect(html).to have_css("label", text: "Send alerts")
    expect(html).to have_css("p#sample_form_notify_hint", text: "By email")
  end

  it "renders a check box with the label on the right" do
    html = build_form { |form| form.check_box(:notify) }

    expect(html).to have_css("div.flex > input[type='checkbox']#sample_form_notify + span label", text: "Notify")
  end

  it "renders submit with button styles" do
    html = build_form { |form| form.submit("Save", variant: :danger) }

    expect(html).to have_css("input[type='submit'][value='Save'].bg-down")
  end

  describe "check settings fields (spec 011)" do
    let(:check) { Check.new(kind: "keyword", target: "https://example.com", settings: { keyword_mode: "maybe" }) }

    def settings_form(&block)
      Capybara.string(helper.form_with(model: check, url: "/monitors") { |form| form.fields_for(:settings, check.typed_settings, &block) })
    end

    it "shows the parent's settings errors next to the nested field" do
      check.validate

      html = settings_form { |s| s.text_field(:keyword, label: "Keyword") }

      expect(html).to have_css("input[name='check[settings][keyword]'][aria-invalid='true']")
      expect(html).to have_css("p#check_settings_keyword_error", text: "can't be blank")
    end

    it "renders a radio group with a legend, the checked value and the error" do
      check.validate

      html = settings_form { |s| s.radio_group(:keyword_mode, [ %w[Missing present], %w[Found absent] ], label: "Alert when", hint: "Pick one") }

      expect(html).to have_css("fieldset legend", text: "Alert when")
      expect(html).to have_field("Missing", type: "radio")
      expect(html).to have_field("Found", type: "radio")
      expect(html).to have_css("p#check_settings_keyword_mode_hint", text: "Pick one")
      expect(html).to have_css("p#check_settings_keyword_mode_error")
    end
  end
end
