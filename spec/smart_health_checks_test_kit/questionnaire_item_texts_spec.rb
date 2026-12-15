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

  def item(link_id)
    items.find { |candidate| candidate.link_id == link_id }
  end

  # The catalogue with one item changed to read `reads` from its group instead.
  def items_reading(link_id, reads)
    changed = item(link_id)
    changed = changed.with(bindings: changed.bindings.map { |binding| binding.with(elements: reads) })
    items.map { |candidate| candidate.link_id == link_id ? changed : candidate }
  end

  it 'types the six extensions defined outside the IG package from the extension type table' do
    titles = texts.to_h { |text| [text.item.link_id, text.title] }

    expect(titles.values_at('8acde9f8-7a91-4f0c-9216-38531ec984ef', '83814495-3a81-43f4-88df-42186cce516a',
                            '311d83bb-f22e-4f60-9b50-b6e38dd2059b', '540b1034-7c9a-4aba-a9ef-afb77d445a58',
                            'f669a4fe-4818-429a-8847-d20da88d2bb3', '56ef44bb-3d1d-4972-aad1-834b69185d61'))
      .to eq(['Can populate indigenousStatus (Coding) in Aboriginal and/or Torres Strait Islander status',
              'Can populate closingTheGapRegistration (boolean) in Registered for Closing the Gap PBS Co-payment Measure (CTG)',
              'Can populate noFixedAddress (boolean) in Home address > No fixed address',
              'Can populate individualPronouns (CodeableConcept) in Preferred pronouns',
              'Can populate genderIdentity (CodeableConcept) in Gender identity',
              'Can populate recordedSexOrGender (CodeableConcept) in Sex assigned at birth'])
  end

  it 'stops generation, naming the extension, when a form reads an extension in neither the IG package nor the table' do
    birth_place = 'http://hl7.org/fhir/StructureDefinition/patient-birthPlace'
    changed = items_reading('8acde9f8-7a91-4f0c-9216-38531ec984ef', ["extension[url=#{birth_place}].value"])

    expect { described_class.new(items: changed, ig_resources:).texts }
      .to raise_error(/Extension #{Regexp.escape(birth_place)} is in neither the IG package nor the extension type table/)
  end

  it 'stops generation when the title derived for a listed item differs from its listed name' do
    labels = described_class::LABELS.merge('obs-bmi-newresult' => 'BMI (calculated) > New result')

    expect { described_class.new(items:, ig_resources:, labels:).texts }
      .to raise_error(/obs-bmi-newresult: "Can use Patient.birthDate \(date\), value \(Quantity\) and effective \(dateTime\) to calculate BMI \(calculated\) > New result", listed as "[^"]+ to calculate BMI > New result"/)
  end

  it 'names an item the list does not hold by the rules alone, without stopping generation' do
    later_item = item('cvdrisk-bmi-weight-decimal').with(link_id: 'a-later-ig-item')

    later_text = described_class.new(items: items + [later_item], ig_resources:).texts.find { |text| text.item.equal?(later_item) }

    expect(later_text.title).to eq('Can populate value (Quantity) in Body mass index (BMI) > Weight')
  end

  it 'stops generation when an override table or the list names an item no form has' do
    labels = described_class::LABELS.merge('a-removed-item' => 'Gone')
    names = YAML.load_file(described_class::NAMES_FILE)
    names['Patient'] = names['Patient'].merge('another-removed-item' => 'Can populate name (HumanName) in Gone')

    expect { described_class.new(items:, ig_resources:, labels:).texts }.to raise_error(/no form has: a-removed-item/)
    expect { described_class.new(items:, ig_resources:, names:).texts }.to raise_error(/no form has: another-removed-item/)
  end

  it 'stops generation when the extension type table holds an extension no form reads' do
    extension_types = SmartHealthChecksTestKit::QuestionnaireGenerator::ProfileElements::EXTENSION_TYPES.merge('birthPlace' => 'Address')

    expect { described_class.new(items:, ig_resources:, extension_types:).texts }
      .to raise_error(/Extension type table rows no form reads: birthPlace/)
  end
end
