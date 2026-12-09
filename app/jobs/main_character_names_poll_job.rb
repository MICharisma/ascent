# Reads MainCharacter's event feed every few minutes and refetches the names it
# changed. Does nothing unless MAIN_CHARACTER_ENDPOINT is set.
class MainCharacterNamesPollJob < ApplicationJob
  def perform
    MainCharacterNames.new.poll if MainCharacterNames.enabled?
  end
end
