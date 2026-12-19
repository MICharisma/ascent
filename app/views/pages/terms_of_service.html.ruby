output_buffer << Phlex::HTML.render_in(self) do |html|
  set_meta_tags title: "Terms of Service", description: "Who can use Ascent, what data it collects, and how that data may be used."
  html.div(class: "story-page terms-of-service-page") do
    html.section(class: "story-hero") do
      html.p(class: "story-kicker") { "MICharisma Inc. · Legal" }
      html.h1(class: "story-title") { "Terms of Service" }
      html.p(class: "story-lead") { "Last Updated: October 31, 2026. Welcome to MICharisma Inc. (\"we,\" \"our,\" or \"us\"). By accessing or using our website and services (the \"Service\"), you agree to be bound by these Terms of Service (\"Terms\"). If you do not agree to these Terms, you may not access or use the Service." }
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 1" }
        html.h2(class: "story-section-title") { "Eligibility & Geographic Restrictions (No EU Access)" }
      end
      html.div(class: "story-prose") do
        html.p { "The Service is not offered to, and may not be used by, residents or individuals located in the European Union (EU) or the European Economic Area (EEA). By using the Service, you represent and warrant that you are not located in, or a resident of, the EU or EEA. We reserve the right to restrict or block access from any jurisdiction at our sole discretion." }
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 2" }
        html.h2(class: "story-section-title") { "Data Collection & Future Use" }
      end
      html.div(class: "story-prose") do
        html.p { "We collect data and information provided by users or generated through the use of the Service." }
        html.p do
          html.strong { "Current Use:" }
          html.plain " At this time, we store collected data and do not actively use, process, or monetize it for any purpose beyond what is strictly necessary to maintain the basic operation and security of the Service."
        end
        html.p do
          html.strong { "Future Use & Disclosure:" }
          html.plain " We reserve the right to use collected data for additional purposes in the future. If we begin using collected data for any new purpose, we will update these Terms and disclose those uses prior to or at the time such use begins."
        end
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 3" }
        html.h2(class: "story-section-title") { "Cookies" }
      end
      html.div(class: "story-prose") do
        html.p { "Our only cookies originate from our own domain (first-party cookies) to support essential site functionality and session management. We do not use third-party cookies, and our cookies are not used for advertising of goods or services." }
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 4" }
        html.h2(class: "story-section-title") { "Public Figures & Content" }
      end
      html.div(class: "story-prose") do
        html.p { "The Service may display publicly available information, names, likenesses, or references relating to public figures." }
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 5" }
        html.h2(class: "story-section-title") { "Data & Content Removal Requests" }
      end
      html.div(class: "story-prose") do
        html.p do
          html.strong { "User Data Removal:" }
          html.plain " Users may request the removal and deletion of their data at any time."
        end
        html.p do
          html.strong { "Public Figure Removal:" }
          html.plain " Any public figure (or their authorized representative) displayed on the Service may request the removal of their profile, likeness, or associated information."
        end
        html.p do
          html.strong { "How to Request:" }
          html.plain " Upon receiving a verified removal request, MICharisma Inc. will process and fulfill the removal within a reasonable timeframe."
        end
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 6" }
        html.h2(class: "story-section-title") { "Disclaimer of Warranties & Limitation of Liability" }
      end
      html.div(class: "story-prose") do
        html.p { "The Service is provided on an \"AS IS\" and \"AS AVAILABLE\" basis without warranties of any kind, whether express or implied. To the fullest extent permitted by applicable law, MICharisma Inc. shall not be liable for any indirect, incidental, special, consequential, or punitive damages, or any loss of data, use, or profits arising out of or related to your use of the Service." }
      end
    end
    html.section(class: "story-section") do
      html.div(class: "story-section-heading") do
        html.p(class: "story-section-kicker") { "Section 7" }
        html.h2(class: "story-section-title") { "Changes to These Terms" }
      end
      html.div(class: "story-prose") do
        html.p { "MICharisma Inc. may modify these Terms at any time—including to disclose new uses of collected data. When we make changes, we will update the \"Last Updated\" date at the top of this page. Your continued use of the Service after any update constitutes your acceptance of the revised Terms." }
      end
    end
  end
end
