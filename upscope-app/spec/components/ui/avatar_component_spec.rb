require "rails_helper"

RSpec.describe Ui::AvatarComponent, type: :component do
  {
    "Samay Jain" => "SJ",
    "samay" => "S",
    "" => "?",
    nil => "?",
    "Mary Ann Lee" => "ML"
  }.each do |name, initials|
    it "shows #{initials} for #{name.inspect}" do
      render_inline(described_class.new(name: name))

      expect(page).to have_css("span.rounded-full", text: initials, exact_text: true)
    end
  end

  it "renders the large size" do
    render_inline(described_class.new(name: "Samay Jain", size: :lg))

    expect(page).to have_css("span.size-10")
  end
end
