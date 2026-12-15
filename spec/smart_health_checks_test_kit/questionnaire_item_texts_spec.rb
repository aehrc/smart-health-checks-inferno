# frozen_string_literal: true

require 'yaml'
require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_texts'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemTexts do
  def self.suite
    @suite ||= begin
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(File.expand_path('../..', __dir__)) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040.json']))
        ig_resources = generator::IGLoader.new(nil).load
        groups = generator::IGMetadataExtractor.new(ig_resources).extract.ordered_groups.compact
        { ig_resources:, items: SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue.new(ig_resources:, groups:).items }
      end
    end
  end

  let(:ig_resources) { self.class.suite[:ig_resources] }
  let(:items) { self.class.suite[:items] }
  let(:texts) { described_class.new(items:, ig_resources:).texts }

  it 'gives the questionnaire items the 101 names of the test list, in their groups' do
    names = YAML.load_file(File.expand_path('../../lib/smart_health_checks_test_kit/questionnaire_generator/test_names.yml', __dir__))
    titles = texts.group_by { |text| text.item.group.title }
                  .transform_values { |group_texts| group_texts.to_h { |text| [text.item.link_id, text.title] } }

    expect(names.values.sum(&:size)).to eq(101)
    expect(titles).to eq(names)
  end
end
