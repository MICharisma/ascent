class Citizen < ApplicationRecord
  include Engagements::Engageable
  include Illustrated
  include DimensionRated

  rating_dimension :familiarity, question: "How well do you know this person?", low_label: "Unfamiliar", high_label: "Very familiar"
  rating_dimension :trustworthiness, question: "How much do you trust this person?", low_label: "Distrust", high_label: "Fully trust"
  rating_dimension :competence, question: "How capable is this person at public service?", low_label: "Incapable", high_label: "Highly capable"

  MAIN_CHARACTER_NAMESPACE = "MIC".freeze
  MAIN_CHARACTER_CATALOG = "MAIN".freeze
  MAIN_CHARACTER_PREFIX = "#{MAIN_CHARACTER_NAMESPACE}-#{MAIN_CHARACTER_CATALOG}-".freeze
  ASCENT_CATALOG = "ASC".freeze

  has_many :candidacies, dependent: :destroy
  has_one :main_character_sync, dependent: :delete
  has_one :name_reading, class_name: "CitizenNameReading", dependent: :delete
  has_many :main_character_names, dependent: :delete_all
  has_many :races, -> { distinct }, through: :candidacies
  has_many :elections, -> { distinct }, through: :races

  # Ballots name candidates without contact details, and some print only a surname.
  validates :last_name, presence: true
  validates :email, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  # Generated usernames stay provisional until a verified handle replaces them.
  validates :username, uniqueness: true, format: { with: /\A[a-z0-9_]+\z/ }, allow_blank: true
  validates :username_status, inclusion: { in: %w[provisional verified] }, if: :username?

  # Invented candidates in mock elections are kept apart from real people.
  scope :real, -> { where(fictional: false) }
  scope :fictional, -> { where(fictional: true) }
  scope :with_candidacy_details, -> { includes(candidacies: { race: [ :election, { office: :position } ] }) }
  scope :with_recent_candidacies, -> {
    includes(candidacies: { race: [ :election, { office: :position } ] })
      .joins(candidacies: { race: :election })
      .order("elections.election_date DESC")
  }

  OWN_NAME_SQL = "concat_ws(' ', citizens.first_name, citizens.middle_name, citizens.last_name)".freeze
  REFERRING_ROW_SQL = "main_character_names.citizen_id = citizens.id AND main_character_names.purpose = 'referring'".freeze

  # With MainCharacter enabled, a citizen MainCharacter has answered for matches only the names
  # MainCharacter lets Ascent search (its display name and search forms), and one whose
  # name MainCharacter withholds matches nothing. Citizens MainCharacter hasn't been asked about
  # yet match their own name columns.
  MAIN_CHARACTER_SEARCH_SQL = <<~SQL.squish.freeze
    (NOT EXISTS (SELECT 1 FROM main_character_names WHERE #{REFERRING_ROW_SQL}) AND #{OWN_NAME_SQL} ILIKE :pattern)
    OR EXISTS (SELECT 1 FROM main_character_names WHERE #{REFERRING_ROW_SQL}
      AND main_character_names.state = 'current' AND main_character_names.display_name IS NOT NULL
      AND (main_character_names.display_name ILIKE :pattern
        OR EXISTS (SELECT 1 FROM jsonb_array_elements(main_character_names.search_forms) AS form WHERE form->>'exact_text' ILIKE :pattern)))
  SQL

  # The keys Citizen#sort_keys gives, in SQL.
  MAIN_CHARACTER_SORT_SQL = <<~SQL.squish.freeze
    COALESCE(
      (SELECT CASE WHEN main_character_names.state = 'current' AND main_character_names.display_name IS NOT NULL
        THEN COALESCE(main_character_names.name_sort, ARRAY[main_character_names.display_name::text, ''])
        ELSE ARRAY['#{MainCharacterNames::NEUTRAL}', ''] END
       FROM main_character_names WHERE #{REFERRING_ROW_SQL}),
      ARRAY[citizens.last_name::text, concat_ws(' ', citizens.first_name, citizens.middle_name)])
  SQL

  scope :named_like, ->(query) {
    pattern = "%#{sanitize_sql_like(query.strip)}%"
    MainCharacterNames.enabled? ? where(MAIN_CHARACTER_SEARCH_SQL, pattern: pattern) : where("#{OWN_NAME_SQL} ILIKE ?", pattern)
  }
  # Alphabetical by family name, then the other names: the names shown, so
  # the MainCharacter name's family name when MainCharacter is enabled.
  scope :by_name, -> {
    MainCharacterNames.enabled? ? order(Arel.sql(MAIN_CHARACTER_SORT_SQL), :id) : order(:last_name, :first_name, :id)
  }
  scope :with_names, -> { includes(:main_character_names) }
  # Citizens with a candidacy in any of the races given.
  scope :ran_in, ->(races) { where(id: Candidacy.where(race: races).select(:citizen_id)) }

  def full_name
    [ first_name, middle_name, last_name ].compact.join(" ")
  end

  # The name pages show: the MainCharacter name when MainCharacter is enabled (display_name).
  # full_name stays the citizen's own name, as printed on ballots.
  def name
    display_name
  end

  # The name to show for this citizen. With MainCharacter enabled, that is the name MainCharacter
  # authorizes (main_character_names): a neutral label when MainCharacter has none Ascent may
  # show, and the citizen's own name until MainCharacter has been asked. The name
  # columns stay Ascent's source data and ballot spelling, and are never
  # overwritten from MainCharacter.
  def display_name(purpose: "referring")
    return full_name unless MainCharacterNames.enabled?

    row = main_character_name(purpose)
    row ? row.label || MainCharacterNames::NEUTRAL : full_name
  end

  # The family name in display_name, for mentions such as "Walker leads".
  # The whole display_name when the name has no family name, or MainCharacter doesn't
  # know which part it is.
  def display_family_name(purpose: "referring")
    parts = display_name_parts(purpose: purpose)
    (parts && NameParts.family(parts)) || display_name(purpose: purpose)
  end

  # What lists sort by: the family name, then the other names, of the name
  # shown. by_name sorts the same way in SQL.
  def sort_keys(purpose: "referring")
    row = main_character_name(purpose) if MainCharacterNames.enabled?
    return [ last_name.to_s, [ first_name, middle_name ].compact_blank.join(" ") ] unless row
    return [ MainCharacterNames::NEUTRAL, "" ] unless row.label
    row.name_sort || [ row.label, "" ]
  end

  # display_name in pieces, each a hash with its text and, for a name piece,
  # its role: given, middle, family, suffix, nickname or other. Nil when MainCharacter
  # doesn't know the name's structure, or shows the neutral label. Without
  # MainCharacter, or before MainCharacter has been asked, the pieces are the name columns.
  def display_name_parts(purpose: "referring")
    return own_name_parts unless MainCharacterNames.enabled?

    row = main_character_name(purpose)
    row ? row.parts : own_name_parts
  end

  def own_name_parts
    [ [ first_name, "given" ], [ middle_name, "middle" ], [ last_name, "family" ] ].reject { |text, _| text.blank? }
      .flat_map { |text, role| [ { "text" => " " }, { "text" => text, "role" => role } ] }.drop(1)
  end

  def main_character_name(purpose)
    main_character_names.find { it.purpose == purpose }
  end

  def main_character_code?
    entity_code.to_s.start_with?(MAIN_CHARACTER_PREFIX)
  end

  # Makes a MainCharacter person code (MIC-MAIN-...) this citizen's canonical code. The
  # Ascent code it replaces (CITIZEN-...) and every earlier alias stay bound
  # to the citizen, so seed manifests, candidacy codes and links that use them
  # keep resolving. The username stays the citizen's handle.
  def adopt_main_character_code!(qualified_code)
    raise ArgumentError, "#{qualified_code.inspect} is not a MainCharacter person code" unless qualified_code.to_s.start_with?(MAIN_CHARACTER_PREFIX)
    return false if entity_code == qualified_code

    transaction do
      lock!
      previous = entity_code
      EntityCode.where(record_type: "Citizen", record_id: id).update_all(canonical_code: qualified_code, updated_at: Time.current)
      if previous.present?
        EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: ASCENT_CATALOG, code: previous)
          .update!(canonical_code: qualified_code, record: self)
      end
      EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: MAIN_CHARACTER_CATALOG, code: qualified_code.delete_prefix(MAIN_CHARACTER_PREFIX))
        .update!(canonical_code: qualified_code, record: self)
      update!(entity_code: qualified_code)
    end
    true
  end
end
