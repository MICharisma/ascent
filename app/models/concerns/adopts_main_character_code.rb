# A place that takes a MainCharacter code (such as MIC-MAIN-LOC-US-NY-NEW_YORK) as its preferred entity_code.
# Its Ascent code and every earlier alias stay bound to it in Ascent's catalog, so seed files, links
# and references that use them keep resolving.
module AdoptsMainCharacterCode
  extend ActiveSupport::Concern

  MAIN_CHARACTER_NAMESPACE = "MIC".freeze
  MAIN_CHARACTER_CATALOG = "MAIN".freeze
  MAIN_CHARACTER_PREFIX = "#{MAIN_CHARACTER_NAMESPACE}-#{MAIN_CHARACTER_CATALOG}-".freeze
  ASCENT_CATALOG = "ASC".freeze

  def main_character_code?
    entity_code.to_s.start_with? MAIN_CHARACTER_PREFIX
  end

  def adopt_main_character_code!(qualified_code)
    raise ArgumentError, "#{qualified_code.inspect} is not a MainCharacter code" unless qualified_code.to_s.start_with? MAIN_CHARACTER_PREFIX
    return false if entity_code == qualified_code

    transaction do
      lock!
      EntityCode.where(record: self).update_all canonical_code: qualified_code, updated_at: Time.current
      keep_ascent_code_as_alias qualified_code
      EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: MAIN_CHARACTER_CATALOG, code: qualified_code.delete_prefix(MAIN_CHARACTER_PREFIX))
        .update! canonical_code: qualified_code, record: self
      update! entity_code: qualified_code
    end
    true
  end

  private

  def keep_ascent_code_as_alias(qualified_code)
    return if entity_code.blank?

    EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: ASCENT_CATALOG, code: entity_code)
      .update! canonical_code: qualified_code, record: self
  end
end
