# frozen_string_literal: true

require "rails_helper"

RSpec.describe Topic do
  it "allows one topic per name, whatever its capitalization" do
    create(:topic, title: "Public Safety")

    duplicate = Topic.new(title: "public safety")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:title]).to include("has already been taken")
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
