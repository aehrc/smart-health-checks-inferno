# frozen_string_literal: true

$VERBOSE = nil

ENV['APP_ENV'] ||= 'test'

require 'database_cleaner/sequel'
require 'webmock/rspec'
WebMock.disable_net_connect!

require 'factory_bot'

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.example_status_persistence_file_path = 'spec/examples.txt'
  config.disable_monkey_patching!
  config.default_formatter = 'doc' if config.files_to_run.one?
  config.order = :random
  Kernel.srand config.seed

  config.before(:suite) do
    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.clean_with(:truncation)
  end

  config.around do |example|
    DatabaseCleaner.cleaning { example.run }
  end

  config.include FactoryBot::Syntax::Methods

  config.before(:suite) do
    FactoryBot.find_definitions
  end
end

require 'inferno/config/application'
require 'inferno/utils/migration'
Inferno::Utils::Migration.new.run

require 'inferno'
# Inferno loads lib/*.rb of the working directory, so booting it here keeps the kit's suites out of the specs.
Dir.chdir(__dir__) { Inferno::Application.finalize! }

# The request helper and shared test kit examples need rack-test, which this bundle does not include.
require Inferno::SpecSupport::FACTORY_BOT_SUPPORT_PATH
require Inferno::SpecSupport::RUNNABLE_HELPER_PATH

FactoryBot.definition_file_paths = [
  Inferno::SpecSupport::FACTORY_PATH
]

FHIR.logger = Inferno::Application['logger']

DatabaseCleaner[:sequel].strategy = :truncation
DatabaseCleaner[:sequel].db = Inferno::Application['db.connection']
