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

  it 'puts an item that needs two kinds of resource in the later group and records the earlier one' do
    two_resource_items = {
      'obs-bmi-newresult' => ['Observation Body Height', 'Patient'],
      'cvdrisk-bmi-height-decimal' => ['Observation Body Height', 'Patient'],
      'obs-bmi-lastresult' => ['Observation Body Weight', 'Observation Body Height']
    }

    groups = two_resource_items.keys.to_h { |link_id| [link_id, [item(link_id).group.title, item(link_id).earlier_group&.title]] }

    expect(groups).to eq(two_resource_items)
  end

  # Builds a catalogue over a one-item form, whose item each of `uses` reads, as `[group title, extension]`.
  def catalogue_of_one_item(type, uses)
    groups = uses.map(&:first).uniq.map { |title| double(title:, profile_url: "https://example.org/#{title}") }
    form = one_item_form(type)
    stub_sources(uses.map { |title, extension| one_use_source(form, groups.find { |group| group.title == title }, extension) })
    described_class.new(ig_resources: nil, groups: groups + [pathology_group])
  end

  def pathology_group
    double(title: 'Observation Pathology Result', profile_url: described_class::LabMatcher::PATHOLOGY_RESULT_PROFILE)
  end

  def one_item_form(type)
    InfernoSuiteGenerator::QuestionnaireUsage::Form.new(
      'resourceType' => 'Questionnaire', 'item' => [{ 'linkId' => 'the-item', 'text' => 'The item', 'type' => type }]
    )
  end

  def one_use_source(form, group, extension)
    use = InfernoSuiteGenerator::QuestionnaireUsage::ItemUse.new(link_id: 'the-item', text: 'The item', extension:)
    double(form:, groups: [group], item_uses: [use])
  end

  def stub_sources(sources)
    allow(InfernoSuiteGenerator::QuestionnaireUsage).to receive(:sources).and_return(sources)
    allow(InfernoSuiteGenerator::QuestionnaireUsage::Query).to receive(:in).and_return([])
  end

  it 'stops generation when an item needs more than two kinds of resource' do
    catalogue = catalogue_of_one_item('decimal', %w[Patient Condition Immunization].map { |title| [title, 'calculatedExpression'] })

    expect { catalogue.items }.to raise_error(/the-item reads from 3 groups: Patient, Condition, Immunization/)
  end

  it 'stops generation when the form uses an item in a way no test kind covers' do
    catalogue = catalogue_of_one_item('string', [%w[Condition answerExpression]])

    expect { catalogue.items }.to raise_error(/the-item: no test kind for its answerExpression/)
  end

  it 'stops generation when the form uses an item in two ways' do
    catalogue = catalogue_of_one_item('string', [%w[Condition initialExpression], %w[Condition enableWhenExpression]])

    expect { catalogue.items }.to raise_error(/the-item has several kinds: populate, show/)
  end

  it 'maps the six laboratory items, which the tracing links to no group, to the Pathology Result group' do
    pathology_items = items.select { |candidate| candidate.group.title == 'Observation Pathology Result' }

    expect(pathology_items.to_h { |candidate| [candidate.link_id, candidate.text] }).to eq(
      '99932a93-8135-47b2-933b-fd751b34b7af' => 'Total Cholesterol',
      'c14b4513-1e20-461d-97f4-4631711adc65' => 'HDL Cholesterol',
      'cvdrisk-totalhdlratio' => 'Ratio of total cholesterol to HDL cholesterol',
      'cvdrisk-hba1c-mmol-decimal' => 'Glycated haemoglobin (HbA1c)',
      'cvdrisk-uacr-decimal' => 'uACR',
      'cvdrisk-egfr-decimal' => 'eGFR'
    )
    expect(pathology_items.map(&:earlier_group)).to all(be_nil)
  end

  it 'tells what the form does with each item' do
    kinds = {
      'obs-weight-lastresult' => :populate,
      'history-atrial-fibrillation-boolean' => :populate,
      'obs-bmi-lastresult' => :calculate,
      'obs-bmi-newresult' => :calculate,
      'cvdrisk-totalhdlratio' => :calculate,
      '96dc7c22-d003-459c-8a56-f6cd182fc077' => :show,
      'obs-weight-newresult' => :create,
      'allergysummary' => :update
    }

    expect(kinds.keys.to_h { |link_id| [link_id, item(link_id)&.kind] }).to eq(kinds)
  end

  it 'gives no entry to a group item that only sets the population context or visibility of its children' do
    containers = %w[
      vaccinesprevious f1262ade-843c-4eba-a86d-51a9c97d134b edc081ea-b5ba-4234-9234-8ee598c2f95f
      c22390d3-1be6-4fd1-b775-6443b7239a6b df1475ea-bf7e-4bf0-a69f-7f9608c3ed3c
    ]

    expect(items.map(&:link_id) & containers).to be_empty
  end

  it 'holds the 101 items of the test list, in the groups of the list' do
    reading_items, writing_items = items.partition { |candidate| %i[populate calculate show].include?(candidate.kind) }

    expect(reading_items.map { |candidate| candidate.group.title }.tally).to eq(
      'Patient' => 29, 'Condition' => 7, 'MedicationStatement' => 5, 'AllergyIntolerance' => 4, 'Immunization' => 4,
      'Observation Blood Pressure' => 4, 'Observation Body Height' => 6, 'Observation Body Weight' => 4,
      'Observation Head Circumference' => 2, 'Observation Heart Rate' => 2, 'Observation Heart Rhythm' => 2,
      'Observation Waist Circumference' => 2, 'Observation Smoking Status' => 6, 'Observation Pathology Result' => 6,
      'Questionnaire Response' => 2
    )
    expect(writing_items.map { |candidate| [candidate.group.title, candidate.kind] }.tally).to eq(
      ['AllergyIntolerance', :create] => 1, ['Condition', :create] => 1, ['Immunization', :create] => 1,
      ['MedicationStatement', :create] => 1, ['Observation Blood Pressure', :create] => 1,
      ['Observation Body Height', :create] => 2, ['Observation Body Weight', :create] => 1,
      ['Observation Head Circumference', :create] => 1, ['Observation Heart Rate', :create] => 1,
      ['Observation Heart Rhythm', :create] => 1, ['Observation Waist Circumference', :create] => 1,
      ['Observation Smoking Status', :create] => 1,
      ['AllergyIntolerance', :update] => 1, ['Condition', :update] => 1, ['MedicationStatement', :update] => 1
    )
  end

  it 'leaves out the items the test list puts out of scope' do
    out_of_scope = [
      'Latest available result', 'Blood pressure-lowering medicines', 'Lipid-modifying medicines',
      'Antithrombotic medicines', 'Use of insulin within last 6 months'
    ]

    expect(items.map(&:text) & out_of_scope).to be_empty
  end

  it 'records no earlier group for an item that needs one kind of resource' do
    expect(item('obs-weight-lastresult')).to have_attributes(group: have_attributes(title: 'Observation Body Weight'), earlier_group: nil)
  end
end
