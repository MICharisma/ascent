class AscentShoutOutWeb < ShoutOutsWeb
  ICON_CLASSES = {
    "flame" => PhlexIcons::Lucide::Flame,
    "heart" => PhlexIcons::Lucide::Heart,
    "medal" => PhlexIcons::Lucide::Medal
  }.freeze

  def self.current_account(controller)
    controller.current_voter
  end

  def self.authenticate!(controller)
    controller.authenticate_voter!
  end

  def self.sign_in_path(view)
    view.main_app.new_voter_session_path
  end

  def self.target_groups(query, _account)
    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query.strip)}%"
    {
      "Citizens" => Citizen.real.with_names.named_like(query).by_name.limit(8),
      "Topics" => Topic.titled_like(query).order(:title).limit(8),
      "Issues" => Issue.titled_like(query).order(:title).limit(8),
      "Stances" => Stance.joins(:approach, candidacy: :citizen)
        .where(citizens: { fictional: false })
        .where("approaches.title ILIKE :pattern OR citizens.id IN (#{Citizen.named_like(query).select(:id).to_sql})", pattern: pattern)
        .includes(:approach, candidacy: [ :citizen, :election ])
        .limit(8)
    }
  end

  def self.identity(view, account)
    view.tag.span(account.display_name.presence || account.handle || account.full_name)
  end

  def self.icon(view, name)
    icon_class = ICON_CLASSES.fetch(name.to_s)
    view.render icon_class.new(class: "icon icon-#{name.to_s.dasherize}", aria: { hidden: true })
  end
end
