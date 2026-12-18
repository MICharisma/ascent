require "rails_helper"

# Production names one host in every canonical link, so search engines don't split a page across the
# Railway domain, www and ascent.ing. Elsewhere the page keeps its own host.
RSpec.describe PageMetaHelper, type: :helper do
  before { allow(helper).to receive(:request).and_return(ActionDispatch::TestRequest.create("HTTP_HOST" => "ascent.up.railway.app", "PATH_INFO" => "/glossary")) }

  it "names ascent.ing as the canonical host in production" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))

    expect(helper.canonical_page_url).to eq("https://ascent.ing/glossary")
  end

  it "keeps the serving host on staging, which runs in production mode" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("RAILWAY_ENVIRONMENT_NAME").and_return("staging")

    expect(helper.canonical_page_url).to eq("http://ascent.up.railway.app/glossary")
  end
end
