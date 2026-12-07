class VoterLink < ApplicationRecord
  include OrderedVoterContent
  include ModeratedVoterContent

  normalizes :label, with: -> { PlainText::NORMALIZER.call(it).strip }
  normalizes :url, with: -> { it.strip }
  validates :label, :url, presence: true
  validate :http_url

  def admin_display
    { type_label: "Profile link", title: label, subtitle: "Link from #{voter.full_name}", fields: { "Address" => url } }
  end

  private

  def http_url
    return if url.blank?

    uri = URI.parse(url)
    errors.add(:url, "must be an HTTP or HTTPS URL") unless uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    errors.add(:url, "must be an HTTP or HTTPS URL")
  end
end
