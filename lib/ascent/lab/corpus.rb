# frozen_string_literal: true

module Ascent
  module Lab
    # Words for lab scenario records, drawn from one Random so a SCENARIO_SEED always gives the
    # same people and copy, and `bin/lab refresh` with a new seed gives different ones. The copy
    # is written for the Syracuse suburbs, where the happy_path voters live.
    class Corpus
      DEFAULT_SEED = 20_261_206

      FIRST_NAMES = %w[
        Maureen Darnell Priya Tomasz Keisha Brendan Lucia Hamid Colleen Andre Mei Patrick
        Rosa Dmitri Shanice Kevin Amara Joseph Ingrid Luis Fatima Gregory Noor Theresa
      ].freeze

      LAST_NAMES = %w[
        Kowalski Washington Raman DeLuca Okafor Brennan Morales Haddad Sullivan Pierce Chen
        Gallagher Ortiz Petrov Jenkins Murphy Nwosu Lombardi Lindgren Castillo Rahman Hughes
      ].freeze

      STATEMENTS = [
        "I ride the Centro 72 to work downtown, so bus frequency on West Genesee Street decides my vote more than anything on a mailer.",
        "Our basement has flooded twice since 2023. I want the town to finish the Nine Mile Creek drainage study and publish the schedule.",
        "I coach Little League at Camillus Park. Whoever keeps the fields and the pool open in July gets my attention.",
        "The Micron plant in Clay will change this county. I want a plan for housing and schools before the traffic arrives, not after.",
        "I'm a nurse at Upstate. Ask me about clinic hours and I'll talk your ear off.",
        "Plow routes on the side streets matter in February. I judge the highway superintendent race by my street at 6 a.m.",
        "I care about the community grid replacing the I-81 viaduct, and about the neighborhoods that lost homes to it the first time.",
        "Retired teacher. I read every school board budget line, and I want the district to explain the ones it can't cut.",
        "Small business owner on Milton Avenue. Property tax predictability is worth more to me than any one-time rebate.",
        "I walk the Erie Canal towpath most mornings. Trails, parks and Onondaga Lake cleanup are on my ballot every year."
      ].freeze

      LINKS = [
        [ "Onondaga County Board of Elections", "https://www.ongov.net/elections/" ],
        [ "Town of Camillus meeting agendas", "https://www.townofcamillus.com/" ],
        [ "Centro bus routes", "https://www.centro.org/" ],
        [ "Onondaga Lake cleanup progress", "https://www.dec.ny.gov/" ],
        [ "My garden club's native-plant list", "https://www.example.org/westvale-garden-club" ],
        [ "West Genesee school district budget", "https://www.westgenesee.org/" ]
      ].freeze

      # Addressed to real candidates, so they say what the voter thinks and claim nothing the
      # candidate did.
      SHOUT_OUTS = [
        "Thank you for running. Local races need people willing to take the hard questions.",
        "I'd like to hear more about your plan for side-street plowing. It decides my vote.",
        "Candidates who publish their budget priorities earn my attention. I hope you'll share yours.",
        "Thanks for putting your name on the ballot. Westvale is paying attention.",
        "Please keep clinic hours for shift workers in the conversation. It matters on my block.",
        "Glad to have a real choice in this race. Good luck to everyone running."
      ].freeze

      ISSUE_SHOUT_OUTS = [
        "This deserves more attention than it gets at budget hearings.",
        "Everyone on my street has a story about this one.",
        "Glad to see candidates finally getting specific here."
      ].freeze

      SLATES = [
        [ "Camillus picks for November", "The candidates I'm backing on my own ballot, best first, with the reason for each." ],
        [ "Who has a real transit plan", "Ranked by how specific they got about bus frequency, routes and cost." ],
        [ "Flood-ready Onondaga County", "Candidates and issues for anyone whose basement has taken water." ],
        [ "School budget watch", "Where the candidates stand on school funding, from most to least detailed." ]
      ].freeze

      attr_reader :seed

      def initialize(seed: DEFAULT_SEED)
        @seed = Integer(seed)
        @random = Random.new(@seed)
        @names = FIRST_NAMES.shuffle(random: Random.new(@seed)).zip(LAST_NAMES.shuffle(random: Random.new(@seed + 1)))
      end

      def random
        @random
      end

      # The nth person in this seed's cast, as [first name, last name].
      def person(index)
        @names.fetch(index % @names.length)
      end

      def statements(count)
        STATEMENTS.sample(count, random: @random)
      end

      def links(count)
        LINKS.sample(count, random: @random)
      end

      def shout_out(index)
        SHOUT_OUTS.fetch((@seed + index) % SHOUT_OUTS.length)
      end

      def issue_shout_out(index)
        ISSUE_SHOUT_OUTS.fetch((@seed + index) % ISSUE_SHOUT_OUTS.length)
      end

      def slate(index)
        SLATES.fetch((@seed + index) % SLATES.length)
      end

      # A mountain rating on Ascent's 0–500 scale, rounded to the nearest 5 as the editor does.
      def rating(around)
        ((around + @random.rand(-90..90)).clamp(0, 500) / 5.0).round * 5
      end
    end
  end
end
