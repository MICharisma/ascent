require "rails_helper"

RSpec.describe "Shout-outs layout", type: :system do
  let(:voter) { create(:voter) }
  let(:citizen) { create(:citizen, first_name: "Elena", last_name: "Rivera", fictional: false) }

  def publish(message, **style)
    draft = ShoutOutDraft.create!(author: voter, targets: [ citizen ], message: message, **style)
    ShoutOutSubmission.call(draft: draft, revision: draft.lock_version).tap do |shout_out|
      shout_out.settle_review!("approve")
      shout_out.update!(moderation_status: "approved")
    end
  end

  def expect_samples_to_fit
    lines = page.evaluate_script("[...document.querySelectorAll('.blast-option .shout-out-message-text')].map(text => text.getClientRects().length)")
    expect(lines).to eq([ 1 ] * 6)

    room = page.evaluate_script(<<~JS)
      [...document.querySelectorAll(".boom-swatch")].map(swatch => {
        const name = document.createRange()
        name.selectNodeContents(swatch)
        return swatch.getBoundingClientRect().right - name.getBoundingClientRect().right
      })
    JS
    expect(room).to all(be_positive)
  end

  it "fits a long message on a phone in every blast" do
    ShoutOuts.blasts.each do |blast|
      publish "Took every question about the transportation-infrastructure referendum, then stayed to stack the chairs.", blast: blast
    end
    phone_viewport
    expect_pages_to_fit feed_path
    widest = page.evaluate_script("Math.max(...[...document.querySelectorAll('.shout-out-message-text')].map(text => text.getBoundingClientRect().right))")
    expect(widest).to be < rect(".shout-out-card")["right"]
  end

  it "fits each sample in the composer inside its tile, on a phone and beside the preview" do
    sign_in voter
    visit new_shout_out_draft_path
    expect_samples_to_fit
    phone_viewport
    expect_samples_to_fit
  end

  it "holds every blast and boom still for visitors who prefer reduced motion" do
    ShoutOuts.blasts.zip(ShoutOuts.booms.cycle).each { |blast, boom| publish "Thank you for running.", blast: blast, boom: boom }
    prefer_reduced_motion
    visit feed_path
    expect(page).to have_css(".shout-out-card", count: 6)
    expect(page.evaluate_script("document.querySelector('main').getAnimations({ subtree: true }).map(animation => animation.animationName)")).to eq([])
  end
end
