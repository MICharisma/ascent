# frozen_string_literal: true

require "active_support/core_ext/object/blank"
require "fileutils"
require "json"
require "open3"
require "pathname"
require "shellwords"
require "time"

module Ascent
  module Lab
    # Builds a template database from the schema and reference seeds once, then clones it with
    # CREATE DATABASE ... TEMPLATE into disposable ascent_lab_<name> databases, each loaded with an
    # Oaken case from db/oaken/cases. Only the template and ascent_lab_* databases can be dropped,
    # so the default development and test databases are never touched.
    class Manager
      class SafetyError < StandardError; end
      class CommandError < StandardError; end

      DEFAULT_DEV_DB = "ascent_development"
      TEST_DB = "ascent_test"
      TEMPLATE_DB = "ascent_template_reference"
      LAB_DB_PREFIX = "ascent_lab_"
      LAB_DB_PATTERN = /\Aascent_lab_[a-z0-9_]+\z/
      DATABASE_ENV = "ASCENT_DEV_DATABASE"
      # A clone of the template with no case loaded, for trying imports and seeders.
      BLANK_PROFILE = "ingest_lab"

      def self.profiles(root)
        Pathname.new(root).glob("db/oaken/cases/*.rb").map { it.basename(".rb").to_s }.sort + [ BLANK_PROFILE ]
      end

      def initialize(root:, io: $stdout)
        @root = Pathname.new(root)
        @io = io
      end

      def profiles
        self.class.profiles(@root)
      end

      # Rebuilds the template from db/schema.rb and the reference seeds (about ten minutes), or with
      # from: clones an existing database such as ascent_development in seconds.
      def build_template(from: nil)
        assert_development!
        drop_database_if_exists!(TEMPLATE_DB)

        if from
          assert_safe_identifier!(from)
          raise SafetyError, "Refusing to snapshot the test database" if from == TEST_DB
          raise SafetyError, "Source database #{from} does not exist" unless database_exists?(from)

          @io.puts "Cloning #{from} -> #{TEMPLATE_DB}..."
          terminate_connections!(from)
          exec_psql!("CREATE DATABASE #{quote_ident(TEMPLATE_DB)} TEMPLATE #{quote_ident(from)}")
        else
          @io.puts "Loading the schema and reference seeds into #{TEMPLATE_DB}..."
          exec_psql!("CREATE DATABASE #{quote_ident(TEMPLATE_DB)} ENCODING 'UTF8'")
          run_rails!(TEMPLATE_DB, "db:schema:load")
          run_rails!(TEMPLATE_DB, "db:seed")
        end

        write_db_comment!(TEMPLATE_DB, "role" => "template", "source" => from || "schema and reference seeds",
          "built_at" => Time.now.utc.iso8601)
        @io.puts "Template ready: #{TEMPLATE_DB}"
        TEMPLATE_DB
      end

      def create(profile, seed: nil, name: nil, refresh: false)
        assert_development!
        profile = validate_profile!(profile)
        target_db = resolve_lab_db_name(name || profile)
        seed = Integer(seed || generate_seed)

        if database_exists?(target_db)
          raise SafetyError, "#{target_db} already exists; use `bin/lab refresh #{name || profile}`" unless refresh

          @io.puts "Dropping #{target_db}..."
          drop_database_if_exists!(target_db)
        end

        build_template unless database_exists?(TEMPLATE_DB)
        terminate_connections!(TEMPLATE_DB)
        exec_psql!("CREATE DATABASE #{quote_ident(target_db)} TEMPLATE #{quote_ident(TEMPLATE_DB)}")
        write_db_comment!(target_db, "role" => "lab", "profile" => profile, "seed" => seed,
          "template" => TEMPLATE_DB, "refreshed_at" => Time.now.utc.iso8601)

        if profile == BLANK_PROFILE
          run_rails!(target_db, "lab:migrate")
          @io.puts "Created #{target_db}, a clean copy of #{TEMPLATE_DB}."
        else
          @io.puts "Loading Oaken case `cases/#{profile}` (seed #{seed}) into #{target_db}..."
          run_rails!(target_db, "lab:seed[#{profile}]", extra_env: { "SCENARIO_SEED" => seed.to_s })
        end
        target_db
      end

      def refresh(profile, seed: nil, name: nil)
        create(profile, seed: seed, name: name, refresh: true)
      end

      def use(target)
        assert_development!

        if target.nil? || target == "default"
          lab_file.delete if lab_file.exist?
          touch_restart!
          @io.puts "Switched back to #{DEFAULT_DEV_DB}."
          return DEFAULT_DEV_DB
        end

        target_db = resolve_lab_db_name(target)
        raise SafetyError, "#{target_db} does not exist. Create it with `bin/lab create #{target}`." unless database_exists?(target_db)

        FileUtils.mkdir_p(lab_file.dirname)
        lab_file.write("#{target_db}\n")
        touch_restart!
        @io.puts "Switched the app and CLI to #{target_db}."
        target_db
      end

      def drop(target)
        assert_development!
        target_db = resolve_lab_db_name(target)
        drop_database_if_exists!(target_db)

        if lab_file.exist? && lab_file.read.strip == target_db
          lab_file.delete
          touch_restart!
          @io.puts "Switched back to #{DEFAULT_DEV_DB}."
        end
        @io.puts "Dropped #{target_db}."
        target_db
      end

      def status
        active = active_dev_db
        @io.puts "Active database: #{active}"
        @io.puts format("%-34s %-9s %-12s %-8s %s", "DATABASE", "SIZE", "PROFILE", "SEED", "UPDATED")
        query_databases.each do |row|
          meta = parse_comment(row[:comment])
          @io.puts format("%-34s %-9s %-12s %-8s %s", "#{row[:name] == active ? '* ' : '  '}#{row[:name]}", row[:size],
            meta["profile"] || meta["role"] || (row[:name] == DEFAULT_DEV_DB ? "default" : "-"),
            meta["seed"] || "-", meta["refreshed_at"] || meta["built_at"] || "-")
        end
      end

      def validate_lab_db_name!(name)
        db = name.to_s.strip
        raise SafetyError, "Unsafe database target #{db.inspect}; it must match #{LAB_DB_PREFIX}<name> ([a-z0-9_]+)" unless db.match?(LAB_DB_PATTERN)

        db
      end

      private

      def lab_file
        @root.join("tmp/lab_database")
      end

      def assert_development!
        env = ENV.fetch("RAILS_ENV", "development")
        raise SafetyError, "bin/lab only runs in development (RAILS_ENV is #{env.inspect})" unless env == "development"

        url = ENV["DATABASE_URL"].to_s
        if !url.empty? && !url.match?(%r{\Apost(?:gres(?:ql)?|gis)://(?:[^@/]+@)?(?:localhost|127\.0\.0\.1|\[::1\])(?::\d+)?/}i)
          raise SafetyError, "Refusing to work against a DATABASE_URL that is not on localhost"
        end
      end

      def assert_safe_identifier!(name)
        raise SafetyError, "Invalid PostgreSQL identifier: #{name.inspect}" unless name.to_s.match?(/\A[a-zA-Z_][a-zA-Z0-9_]*\z/)
      end

      def validate_profile!(profile)
        profile = profile.to_s.strip
        raise SafetyError, "Unknown lab profile #{profile.inspect}. Choose one of: #{profiles.join(', ')}" unless profiles.include?(profile)

        profile
      end

      def resolve_lab_db_name(name)
        raw = name.to_s.strip
        validate_lab_db_name!(raw.start_with?(LAB_DB_PREFIX) ? raw : "#{LAB_DB_PREFIX}#{raw}")
      end

      def active_dev_db
        ENV[DATABASE_ENV].to_s.strip.presence || (lab_file.read.strip.presence if lab_file.exist?) || DEFAULT_DEV_DB
      end

      def generate_seed
        (Time.now.to_i % 900_000) + 100_000
      end

      def database_exists?(db_name)
        assert_safe_identifier!(db_name)
        exec_psql!("SELECT 1 FROM pg_database WHERE datname = #{quote_literal(db_name)}").strip == "1"
      end

      def drop_database_if_exists!(db_name)
        assert_safe_identifier!(db_name)
        raise SafetyError, "Refusing to drop #{db_name}" unless db_name == TEMPLATE_DB || db_name.match?(LAB_DB_PATTERN)
        return unless database_exists?(db_name)

        terminate_connections!(db_name)
        exec_psql!("DROP DATABASE #{quote_ident(db_name)}")
      end

      def terminate_connections!(db_name)
        exec_psql!(<<~SQL)
          SELECT pg_terminate_backend(pid) FROM pg_stat_activity
          WHERE datname = #{quote_literal(db_name)} AND pid <> pg_backend_pid();
        SQL
      end

      def write_db_comment!(db_name, metadata)
        exec_psql!("COMMENT ON DATABASE #{quote_ident(db_name)} IS #{quote_literal(JSON.generate(metadata))}")
      end

      def query_databases
        sql = <<~SQL
          SELECT d.datname, pg_size_pretty(pg_database_size(d.datname)),
                 COALESCE(pg_catalog.shobj_description(d.oid, 'pg_database'), '')
          FROM pg_catalog.pg_database d
          WHERE d.datname IN (#{quote_literal(DEFAULT_DEV_DB)}, #{quote_literal(TEMPLATE_DB)})
             OR d.datname LIKE '#{LAB_DB_PREFIX}%'
          ORDER BY d.datname <> #{quote_literal(DEFAULT_DEV_DB)}, d.datname <> #{quote_literal(TEMPLATE_DB)}, d.datname;
        SQL
        exec_psql!(sql, field_separator: "\t").lines.filter_map do |line|
          name, size, comment = line.chomp.split("\t", 3)
          { name: name, size: size.to_s, comment: comment.to_s } if name.present?
        end
      end

      def parse_comment(raw)
        raw.to_s.strip.empty? ? {} : JSON.parse(raw)
      rescue JSON::ParserError
        {}
      end

      def exec_psql!(sql, field_separator: nil)
        cmd = [ "psql", "-d", "postgres", "-X", "-q", "-t", "-A", "-v", "ON_ERROR_STOP=1" ]
        cmd.push("-F", field_separator) if field_separator
        cmd.push("-c", sql)
        stdout, stderr, status = Open3.capture3(*cmd)
        raise CommandError, "psql failed (#{status.exitstatus}): #{stderr.strip}" unless status.success?

        stdout
      end

      def run_rails!(db_name, task, extra_env: {})
        env = { "RAILS_ENV" => "development", DATABASE_ENV => db_name }.merge(extra_env)
        system(env, @root.join("bin/rails").to_s, *Shellwords.split(task), chdir: @root.to_s) ||
          raise(CommandError, "bin/rails #{task} failed against #{db_name}")
      end

      def touch_restart!
        FileUtils.mkdir_p(@root.join("tmp"))
        FileUtils.touch(@root.join("tmp/restart.txt"))
      end

      def quote_ident(name)
        assert_safe_identifier!(name)
        %("#{name}")
      end

      def quote_literal(value)
        "'#{value.to_s.gsub("'", "''")}'"
      end
    end
  end
end
