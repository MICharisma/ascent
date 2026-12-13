require "rails_helper"

RSpec.describe "Candidate Roll Call", type: :request do
  let(:voter) { create(:voter) }

  it "requires a signed-in voter" do
    get roll_calls_path
    expect(response).to redirect_to(new_voter_session_path)
  end

  it "plays a ballot-line and office question scoped to the voter" do
    sign_in voter
    line = create(:candidacy, party_label: "Civic Coalition")
    create(:candidacy, race: line.race, party_label: "Local First")
    create(:candidacy, race: line.race, citizen: create(:citizen, fictional: true))
    get citizens_path
    expect(response.parsed_body.at_css('a[href="/roll-call"]')).to be_present
    post roll_calls_path, params: { game_type: "connections" }
    round = voter.roll_call_rounds.sole
    expect(round.length).to eq(2)
    follow_redirect!
    expect(response.parsed_body.text).to include(line.race.office.name, "Ballot line")
    post pause_roll_call_path(round)
    expect(round.reload).to be_paused
    post resume_roll_call_path(round)
    post answer_roll_call_path(round), params: { choice_id: SecureRandom.uuid, position: 0 }
    expect(round.game_attempts).to be_empty
    post answer_roll_call_path(round), params: { choice_id: round.question.fetch("target_id"), position: 0 }
    expect(round.current_attempt).to be_correct
    expect(MountainRating.count).to eq(0)
    sign_in create(:voter)
    post advance_roll_call_path(round), params: { position: 0 }
    expect(response).to have_http_status(:not_found)
    expect(round.reload.position).to eq(0)
  end

  it "does not expose a withdrawn name as a clue or distractor" do
    sign_in voter
    first, second = create_list(:candidacy, 2)
    post roll_calls_path, params: { game_type: "name_ciphers" }
    round = voter.roll_call_rounds.sole
    first.citizen.update!(fictional: true)
    get roll_call_path(round)
    expect(response).to redirect_to(roll_calls_path)
    expect(response.body).not_to include(second.citizen.display_name)
  end
end
