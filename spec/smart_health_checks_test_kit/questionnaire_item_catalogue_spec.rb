# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue do
  def self.catalogue_items
    @catalogue_items ||= begin
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(File.expand_path('../..', __dir__)) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040-wip-forms.json']))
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

  it 'gives one entry per linkId, although the IG holds the items in unlisted section forms too' do
    expect(items).not_to be_empty
    expect(items.map(&:link_id)).to eq(items.map(&:link_id).uniq)
    expect(item('2fee2d51-7828-4178-b8c1-35edd32ba338')).to have_attributes(text: 'Street address')
  end

  it 'lists the health check as the only questionnaire to generate tests for' do
    expect(SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS).to eq(['AboriginalTorresStraitIslanderHealthCheck'])
  end

  it 'is built while questionnaire usage tracing is off in the suite config' do
    expect(items).not_to be_empty
    expect(Registry.get(:config_keeper).questionnaire_usage_tracing?).to be(false)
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

  let(:form_and_item) { 'Questionnaire AboriginalTorresStraitIslanderHealthCheck item the-item' }

  # Builds a catalogue over a one-item form, whose item each of `uses` reads, as `[group title, extension]`.
  # Each use reads `reads` through the form query `query`.
  def catalogue_of_one_item(type, uses, reads: ['code'], query: nil)
    groups = suite_groups(uses.map(&:first).uniq)
    form = one_item_form(type)
    stub_sources(uses.map do |title, extension|
      one_use_source(form, groups.select { |group| group.title == title }, extension, reads:, query:)
    end)
    described_class.new(ig_resources: nil, groups: groups + [pathology_group])
  end

  def suite_groups(titles)
    titles.map { |title| double(title:, resource: title, profile_url: "https://example.org/#{title}") }
  end

  def one_use_source(form, groups, extension, reads: ['code'], query: nil)
    use = InfernoSuiteGenerator::QuestionnaireUsage::ItemUse.new(link_id: 'the-item', text: 'The item', extension:, reads:)
    double(form:, name: groups.first.title, query:, groups:, item_uses: [use])
  end

  def pathology_group
    double(title: 'Observation Pathology Result', resource: 'Observation', profile_url: SmartHealthChecksTestKit::QuestionnaireGenerator::LabMatcher::PATHOLOGY_RESULT_PROFILE)
  end

  def one_item_form(type, id: 'AboriginalTorresStraitIslanderHealthCheck', more_items: [])
    InfernoSuiteGenerator::QuestionnaireUsage::Form.new(
      'resourceType' => 'Questionnaire', 'id' => id,
      'item' => [{ 'linkId' => 'the-item', 'text' => 'The item', 'type' => type }, *more_items]
    )
  end

  def stub_sources(sources)
    allow(InfernoSuiteGenerator::QuestionnaireUsage).to receive(:sources).and_return(sources)
    allow(InfernoSuiteGenerator::QuestionnaireUsage::Query).to receive(:in).and_return([])
  end

  # Builds a catalogue over `forms`, which each read a Condition for their item.
  def catalogue_of_forms(forms)
    groups = suite_groups(%w[Condition])
    stub_sources(forms.map { |form| one_use_source(form, groups, 'initialExpression') })
    described_class.new(ig_resources: nil, groups: groups + [pathology_group])
  end

  it 'takes a shared item from the listed form, although an unlisted form holds more items' do
    listed = one_item_form('string')
    unlisted = one_item_form('string', id: 'Unlisted', more_items: [{ 'linkId' => 'another-item', 'type' => 'string' }])

    expect(catalogue_of_forms([unlisted, listed]).items.map(&:form)).to eq([listed])
  end

  it 'gives no entry to an item only an unlisted form holds, whether its query links to a group or is a laboratory one' do
    listed = one_item_form('string')
    groups = suite_groups(%w[Condition]) << pathology_group
    stub_sources([one_item_form('string', id: 'Unlisted'), listed].map { |form| one_use_source(form, groups.first(1), 'initialExpression') })
    allow(InfernoSuiteGenerator::QuestionnaireUsage::Query).to receive(:in) do |form, _matcher, _ig_resources|
      [one_use_source(form, groups.last(1), 'initialExpression')]
    end

    expect(described_class.new(ig_resources: nil, groups:).items.map(&:form)).to eq([listed])
  end

  it 'gives an item two listed forms share one entry per form' do
    stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', %w[FirstForm SecondForm])
    forms = %w[FirstForm SecondForm].map { |id| one_item_form('string', id:) }

    expect(catalogue_of_forms(forms).items).to contain_exactly(
      have_attributes(form: forms.first, link_id: 'the-item'), have_attributes(form: forms.last, link_id: 'the-item')
    )
  end

  it "takes an item for a calculated one by the health check's list in the health check only" do
    stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', %w[AboriginalTorresStraitIslanderHealthCheck SecondForm])
    stub_const("#{described_class}::CALCULATED", ['the-item'])
    forms = %w[AboriginalTorresStraitIslanderHealthCheck SecondForm].map { |id| one_item_form('string', id:) }

    expect(catalogue_of_forms(forms).items.map(&:kind)).to eq(%i[calculate populate])
  end

  it 'stops generation when a listed form gives no item to test' do
    stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', %w[FirstForm SecondForm])
    catalogue = catalogue_of_forms([one_item_form('string', id: 'FirstForm'), one_item_form('group', id: 'SecondForm')])

    expect { catalogue.items }.to raise_error(/Questionnaire SecondForm gives no form item test/)
  end

  it 'stops generation when an item needs more than two kinds of resource' do
    catalogue = catalogue_of_one_item('decimal', %w[Patient Condition Immunization].map { |title| [title, 'calculatedExpression'] })

    expect { catalogue.items }.to raise_error(/#{form_and_item} reads from 3 groups: Patient, Condition, Immunization/)
  end

  it 'stops generation when the form uses an item in a way no test kind covers' do
    catalogue = catalogue_of_one_item('string', [%w[Condition answerExpression]])

    expect { catalogue.items }.to raise_error(/#{form_and_item}: no test kind for its answerExpression/)
  end

  it 'stops generation when the form uses an item in two ways' do
    catalogue = catalogue_of_one_item('string', [%w[Condition initialExpression], %w[Condition enableWhenExpression]])

    expect { catalogue.items }.to raise_error(/#{form_and_item} is used in several ways: initialExpression, enableWhenExpression/)
  end

  it 'stops generation when a form query links to several groups' do
    groups = suite_groups(%w[Condition Condition])
    stub_sources([one_use_source(one_item_form('string'), groups, 'initialExpression')])
    catalogue = described_class.new(ig_resources: nil, groups: groups + [pathology_group])

    expect { catalogue.items }.to raise_error(/#{form_and_item}: Condition links to 2 groups/)
  end

  it 'stops generation when a form query filters on a parameter the populate tests cannot apply' do
    catalogue = catalogue_of_one_item('string', [%w[Condition initialExpression]], query: 'Condition?onset-age=5')

    expect { catalogue.items }.to raise_error(ArgumentError, /#{form_and_item}: .*no Condition element for onset-age/)
  end

  it 'stops generation when an item reads a resource but none of its elements' do
    catalogue = catalogue_of_one_item('string', [%w[Condition initialExpression]], reads: [])

    expect { catalogue.items }.to raise_error(/#{form_and_item} reads no element of Condition/)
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

  it "records an item's titled ancestors and expression in the assembled form" do
    expect(item('obs-weight-lastresult')).to have_attributes(
      ancestors: ['Examination', 'The tabled observations will display the most recent results available from the ' \
                                 'patient record. New observations may be added.', 'Weight'],
      expression: '%ObsBodyWeightValue'
    )
    expect(item('2fee2d51-7828-4178-b8c1-35edd32ba338').ancestors).to eq(['Patient details', 'Home address', 'Home address'])
  end

  it "records the form's query, source and elements read for each group an item reads from" do
    expect(item('obs-weight-lastresult').bindings).to contain_exactly(have_attributes(
                                                                        group: have_attributes(title: 'Observation Body Weight'), source: 'ObsBodyWeight',
                                                                        query: 'Observation?code=29463-7&_sort=-date&patient={{%patient.id}}', elements: %w[value.value value.system value.code]
                                                                      ))
    expect(item('2fee2d51-7828-4178-b8c1-35edd32ba338').bindings).to contain_exactly(have_attributes(
                                                                                       group: have_attributes(title: 'Patient'), source: 'patient', query: nil,
                                                                                       elements: %w[address address.use address.type address.line]
                                                                                     ))
  end

  it 'lists status as an element of no Observation item, as the forms read it only to choose the result' do
    observation_bindings = items.flat_map(&:bindings).select { |binding| binding.group.resource == 'Observation' }

    expect(observation_bindings.flat_map(&:elements)).not_to include('status')
  end

  it 'records the form that writes a create or update item, with no expression or elements' do
    expect(item('obs-weight-newresult')).to have_attributes(
      expression: nil,
      bindings: contain_exactly(have_attributes(source: 'BodyWeightTemplate', query: nil, elements: []))
    )
  end

  it 'records no earlier group for an item that needs one kind of resource' do
    expect(item('obs-weight-lastresult')).to have_attributes(group: have_attributes(title: 'Observation Body Weight'), earlier_group: nil)
  end
end
