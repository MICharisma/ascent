# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Homepage navigation", type: :system do
  it "keeps every open directory menu inside the phone screen" do
    phone_viewport
    visit root_path
    click_button "Menu"

    within(".nav-menus") do
      all(".nav-group-header", minimum: 1).each do |button|
        button.click
        expect(page).to have_css(".nav-group-content", visible: true)
        panel = rect('.nav-menus [data-dropdown-open="true"] .nav-group-content')
        expect(panel.fetch("left")).to be >= 0
        expect(panel.fetch("right")).to be <= page.evaluate_script("window.innerWidth")
        expect(panel.fetch("bottom")).to be <= rect(".main-navigation").fetch("bottom")
      end
    end
  end
end
