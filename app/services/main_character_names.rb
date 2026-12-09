# Keeps main_character_names in step with MainCharacter, using the client's projection sync
# (MainCharacter::Projection::Sync) against Ascent's own tables. Each Citizen is
# referred to by its MainCharacter person binding, "<MAIN_CHARACTER_SCOPE>:person" and its ID.
#
#   refresh(citizens)  fetch these citizens' names now
#   poll               read the event feed; clear changed rows, then refetch them
#   revalidate         refetch every real citizen (daily), which also adds rows
#                      for newly synced citizens
#
# Each returns { "referring" => :ok | :unavailable | :reset }. An outage
# changes nothing: pages keep showing the stored names.
#
# Needs the main_character-client gem, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN and MAIN_CHARACTER_SCOPE.
class MainCharacterNames
  NEUTRAL = "Citizen".freeze

  def self.enabled?
    ENV["MAIN_CHARACTER_ENDPOINT"].present?
  end

  def self.namespace
    "#{ENV.fetch('MAIN_CHARACTER_SCOPE')}:person"
  end

  def self.reference(citizen_id)
    { namespace: namespace, external_id: citizen_id.to_s }
  end

  def initialize(client: MainCharacterCitizenSync.client)
    @syncs = MainCharacterName::PURPOSES.to_h do |purpose|
      [ purpose, MainCharacter::Projection::Sync.new(client: client, store: Store.new(purpose), purpose: purpose) ]
    end
  end

  def refresh(citizens)
    references = citizens.map { self.class.reference it.id }
    each_purpose { it.refresh references }
  end

  def poll
    each_purpose(&:poll)
  end

  def revalidate
    results = Hash.new { |hash, key| hash[key] = [] }
    Citizen.real.in_batches(of: MainCharacter::Client::DISPLAY_BATCH_LIMIT) do |batch|
      refresh(batch.select(:id)).each { |purpose, result| results[purpose] << result }
    end
    results.transform_values { |list| list.find { it != :ok } || :ok }
  end

  private

  def each_purpose
    @syncs.transform_values { yield it }
  end

  # The store interface MainCharacter::Projection::Sync expects, over main_character_names and
  # main_character_feed_cursors for one purpose.
  class Store
    def initialize(purpose)
      @purpose = purpose
    end

    def get(key)
      record = rows.find_by(citizen_id: citizen_id(key))
      record && to_row(record)
    end

    def put(key, row)
      id = citizen_id(key) or return
      record = rows.find_or_initialize_by citizen_id: id
      record.update!(
        state: row["state"], main_character_entity_id: row["entity_id"], main_character_code: row["code"], display_name: row["display_name"],
        display_parts: row["display_parts"], sort_key: row["sort_key"], name_sort: MainCharacterName.sort_keys(row["display_name"], row["display_parts"], row["sort_key"]), search_forms: row["search_forms"] || [], form_id: row["form_id"], rule_id: row["rule_id"],
        view_version: row["view_version"], fetched_at: row["fetched_at"]
      )
    end

    def delete(key)
      rows.where(citizen_id: citizen_id(key)).delete_all
    end

    def keys
      rows.pluck(:citizen_id).map { key_for it }
    end

    def keys_for_entity(entity_id)
      rows.where(main_character_entity_id: entity_id).pluck(:citizen_id).map { key_for it }
    end

    def cursor
      MainCharacterFeedCursor.find_by(purpose: @purpose)&.cursor
    end

    def save_cursor(cursor)
      MainCharacterFeedCursor.find_or_initialize_by(purpose: @purpose).update! cursor: cursor
    end

    def transaction(&)
      MainCharacterName.transaction(&)
    end

    def purge!
      rows.delete_all
    end

    private

    def rows
      MainCharacterName.where purpose: @purpose
    end

    def key_for(citizen_id)
      MainCharacter::Projection.key MainCharacterNames.reference(citizen_id)
    end

    # MainCharacter may still hold bindings made with pre-UUID integer Citizen IDs; they match no Citizen, so skip them.
    def citizen_id(key)
      reference = JSON.parse key
      raise ArgumentError, "not an Ascent Citizen reference: #{key}" unless reference["namespace"] == MainCharacterNames.namespace
      id = reference.fetch("external_id").to_s
      return id if id.match? ApplicationRecord::UUID_FORMAT
      Rails.logger.info "Skipping MainCharacter reference to a pre-UUID Citizen ID: #{key}"
      nil
    end

    def to_row(record)
      {
        "reference" => MainCharacterNames.reference(record.citizen_id).transform_keys(&:to_s), "entity_id" => record.main_character_entity_id,
        "code" => record.main_character_code, "state" => record.state, "display_name" => record.display_name,
        "display_parts" => record.display_parts, "sort_key" => record.sort_key,
        "search_forms" => record.search_forms, "form_id" => record.form_id, "rule_id" => record.rule_id,
        "view_version" => record.view_version, "fetched_at" => record.fetched_at&.utc&.iso8601
      }
    end
  end
end
