require 'rails_helper'

RSpec.describe "Resource forms", type: :request do
  let(:admin) { create(:admin_voter, first_name: "Rosa", last_name: "Delgado", email: "rosa.delgado@example.com") }

  before { sign_in admin }

  FORMED_RESOURCES = %i[
    approach area_of_concern candidacy county country district election governance_type governing_body
    issue municipality office official_code citizen policy position race rating residence stance state
    topic voter_race_baseline voter year
  ].freeze

  FORMED_RESOURCES.each do |resource|
    it "renders the new and edit #{resource.to_s.humanize.downcase} forms" do
      record = create(resource)
      human = record.model_name.human

      get polymorphic_path(record.class, action: :new)
      expect(response).to have_http_status(:ok)
      form = response.parsed_body.at_css(%(form[action="#{polymorphic_path(record.class)}"][method="post"]))
      expect(form.at_css('input[type="submit"]')["value"]).to eq("Create #{human}")

      get polymorphic_path(record, action: :edit)
      expect(response).to have_http_status(:ok)
      form = response.parsed_body.at_css(%(form[action="#{polymorphic_path(record)}"][method="post"]))
      expect(form.at_css('input[type="hidden"][name="_method"]')["value"]).to eq("patch")
      expect(form.at_css('input[type="submit"]')["value"]).to eq("Update #{human}")
      expect(response.parsed_body.at_css("h1").text).to eq("Editing #{human.downcase}")
    end
  end

  it "labels each field, prefills it, and marks the invalid ones after a failed save" do
    issue = create(:affordable_housing_issue)

    get edit_issue_path(issue)
    page = response.parsed_body
    expect(page.at_css('label[for="issue_title"]').text).to eq("Title")
    expect(page.at_css('label[for="issue_topic_id"]').text).to eq("Topic")
    expect(page.at_css('input#issue_title[name="issue[title]"][type="text"]')["value"]).to eq("Affordable Housing Shortage")
    expect(page.at_css("#issue_topic_id option[selected]")["value"]).to eq(issue.topic_id.to_s)

    post issues_path, params: { issue: { title: "", description: "", topic_id: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css(".form-errors")).to be_present
    topic = response.parsed_body.at_css('select#issue_topic_id.error[name="issue[topic_id]"]')
    expect(topic.at_css('option[value=""][selected]').text).to eq("Select a topic")
  end

  it "keeps the residence form's custom date labels and local registration time" do
    residence = create(:residence, registered_at: Time.zone.local(2026, 11, 3, 7, 5))

    get edit_residence_path(residence)
    page = response.parsed_body
    expect(page.at_css('label[for="residence_started_on"]').text).to eq("Moved in")
    expect(page.at_css('input#residence_started_on[type="date"]')["value"]).to eq("2026-11-03")
    expect(page.at_css('input#residence_registered_at[type="datetime-local"]')["value"]).to eq("2026-11-03T07:05")
  end

  it "saves through the converted form's field names" do
    topic = create(:housing_topic)

    post issues_path, params: { issue: { title: "Eviction Filings Rising", description: "More families face eviction.", topic_id: topic.id } }

    expect(Issue.find_by(title: "Eviction Filings Rising").topic).to eq(topic)
  end
end
