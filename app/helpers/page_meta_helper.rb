# Page titles and the tags search engines and link previews read. Every page is titled "Page · Ascent";
# a page that names nothing falls back to the site's own title and description. Production's canonical links
# all name ascent.ing, whichever host served the page; staging and development keep their own host, so link
# previews there open the record that exists there, and ask search engines to stay away.
module PageMetaHelper
  SITE_NAME = "Ascent"
  PRODUCTION_URL = "https://ascent.ing"
  SITE_DESCRIPTION = "Try expressive approval voting on real races: rank candidates on a mountain, " \
    "then raise your baseline to choose who gets your Yes."

  def page_meta_tags
    display_meta_tags site: SITE_NAME, separator: "·", reverse: true, description: SITE_DESCRIPTION,
      canonical: canonical_page_url, noindex: noindex_site?,
      og: { site_name: SITE_NAME, type: "website", title: :title, description: :description, url: :canonical },
      twitter: { card: "summary" }
  end

  # The title and description a page's header shows, unless the page already set its own.
  def page_meta_defaults(title:, description: nil)
    set_meta_tags({ title:, description: }.compact.reject { |key, _| meta_tags[key].present? })
  end

  def canonical_page_url
    (noindex_site? ? request.base_url : PRODUCTION_URL) + request.path
  end

  def noindex_site?
    !Rails.env.production? || ENV["RAILWAY_ENVIRONMENT_NAME"] == "staging"
  end
end
