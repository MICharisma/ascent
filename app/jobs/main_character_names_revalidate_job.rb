# Refetches every real citizen's names once a day, so a lost event can't
# leave a stale name standing. Does nothing unless MAIN_CHARACTER_ENDPOINT is set.
class MainCharacterNamesRevalidateJob < ApplicationJob
  def perform
    MainCharacterNames.new.revalidate if MainCharacterNames.enabled?
  end
end
