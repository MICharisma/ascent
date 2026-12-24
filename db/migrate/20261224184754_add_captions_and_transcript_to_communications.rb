class AddCaptionsAndTranscriptToCommunications < ActiveRecord::Migration[8.1]
  def change
    add_column :communications, :captions_url, :string
    add_column :communications, :transcript, :text
  end
end
