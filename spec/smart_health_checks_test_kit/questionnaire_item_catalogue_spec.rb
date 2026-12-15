# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue do
  def self.catalogue_items
    @catalogue_items ||= begin
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(File.expand_path('../..', __dir__)) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040.json']))
        ig_resources = generator::IGLoader.new(nil).load
        groups = generator::IGMetadataExtractor.new(ig_resources).extract.ordered_groups.compact
        described_class.new(ig_resources:, groups:).items
      end
    end
  end

  let(:items) { self.class.catalogue_items }

  def item(link_id)
    items.find { |candidate| candidate.link_id == link_id }
  end

  it 'gives one entry per linkId, although the items appear in the assembled form, its root and a section form' do
    expect(items).not_to be_empty
    expect(items.map(&:link_id)).to eq(items.map(&:link_id).uniq)
    expect(item('2fee2d51-7828-4178-b8c1-35edd32ba338')).to have_attributes(text: 'Street address')
  end

  it 'gives no entry to the hidden helper items, which have no text' do
    hidden_helpers = %w[
      allergyIntoleranceId allergysummary-status-hidden allergysummary-comment-hidden
      medicationStatementId regularmedications-summary-current-status-hidden
      regularmedications-summary-current-dosage-hidden regularmedications-summary-current-comment-hidden
      conditionId medicalhistory-status-hidden medicalhistory-abatementdate-hidden
    ]

    expect(items.map(&:text)).to all(match(/\S/))
    expect(items.map(&:link_id) & hidden_helpers).to be_empty
  end
end
