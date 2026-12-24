# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'

# The IG package of the kit, loaded once for all specs.
module IGPackage
  CONFIG_FILES = ['./config.basic.json', './config.040-wip-forms.json'].freeze

  def self.resources
    @resources ||= Dir.chdir(File.expand_path('../..', __dir__)) do
      Registry.register(:config_keeper, InfernoSuiteGenerator::Generator::GeneratorConfigKeeper.new(CONFIG_FILES))
      InfernoSuiteGenerator::Generator::IGLoader.new(nil).load
    end
  end

  def self.items
    @items ||= begin
      groups = InfernoSuiteGenerator::Generator::IGMetadataExtractor.new(resources).extract.ordered_groups.compact
      SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue.new(ig_resources: resources, groups:).items
    end
  end
end
