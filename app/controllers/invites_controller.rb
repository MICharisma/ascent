class InvitesController < ApplicationController
  def index
    influencers = Voter.influencers.with_invite_counts.order(Arel.sql("invite_count DESC"), :id)
    @pagy, @influencers = pagy(influencers)
    connected_ids = current_voter ? current_voter.received_invites.pluck(:inviter_id) : []
    render Views::Invites::IndexView.new(influencers: @influencers, pagy: @pagy, connected_ids: connected_ids)
  end

  def show
    response.headers["Cache-Control"] = "no-store"
    inviter = Voter.find_by(invite_token: params[:token])
    raise ActiveRecord::RecordNotFound unless inviter || voter_signed_in?

    track_analytics "invite_opened", inviter_id: inviter.id, already_signed_in: voter_signed_in? if inviter
    if voter_signed_in?
      redirect_to root_path
    else
      session["devise.inviter_id"] = inviter.id
      redirect_to new_voter_registration_path
    end
  end

  def create
    inviter = Voter.influencers.where(public_influencer: true).visible_to(current_voter).find_by!(invite_token: params[:token])
    if inviter == current_voter
      redirect_to invites_path, alert: "You cannot connect to yourself.", status: :see_other
      return
    end

    connection = current_voter.received_invites.find_or_create_by!(inviter: inviter)
    if connection.previously_new_record?
      track_analytics "connection_created", connection_id: connection.id, inviter_id: inviter.id,
        source: params[:source] == "influencer" ? "influencer" : "leaderboard"
    end
    notice = "You are now connected to this influencer."
    if params[:source] == "influencer"
      respond_to do |format|
        format.turbo_stream do
          badge = Views::Components::InfluencerConnection.new(influencer: inviter, connected: true, source: "influencer")
          render turbo_stream: [
            turbo_stream.update("influencer-count", helpers.pluralize(inviter.invites.count, "connected voter")),
            turbo_stream.update("connection-message", notice),
            turbo_stream.update("influencer-connection", badge)
          ]
        end
        format.html { redirect_to influencer_path(token: inviter.invite_token), notice: notice, status: :see_other }
      end
    else
      # The new connection may change the order, even moving this row to a different page.
      redirect_to invites_path(params.permit(:page)), notice: notice, status: :see_other
    end
  end
end
