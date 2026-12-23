# frozen_string_literal: true

require 'yaml'
require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_call'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_texts'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemTexts do
  def self.suite
    @suite ||= begin
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(File.expand_path('../..', __dir__)) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040-wip-forms.json']))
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

  it 'stops generation when a listed item is in another group than the list says' do
    gender = '418e4a02-de77-48a0-a92a-fe8fcc52b1aa'
    names = YAML.load_file(described_class::NAMES_FILE)
    names['Condition'] = names['Condition'].merge(gender => names['Patient'].delete(gender))

    expect { described_class.new(items:, ig_resources:, names:).texts }
      .to raise_error(/#{gender}: in the Patient group, listed under Condition/)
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

    expect { described_class.new(items:, ig_resources:, labels:).texts }.to raise_error(/the health check does not have: a-removed-item/)
    expect { described_class.new(items:, ig_resources:, names:).texts }.to raise_error(/the health check does not have: another-removed-item/)
  end

  # The health check's item, as another form with the same linkId would hold it.
  def in_another_form(link_id)
    form = InfernoSuiteGenerator::QuestionnaireUsage::Form.new('id' => 'AnotherForm', 'title' => 'Another form',
                                                               'url' => 'https://example.org/another-form')
    item(link_id).with(form:)
  end

  def text_in_another_form(link_id)
    another = in_another_form(link_id)
    described_class.new(items: [*items, another], ig_resources:).texts.find { |text| text.item.equal?(another) }
  end

  it 'gives an item of another form neither the label nor the notes the health check has for its linkId' do
    text = text_in_another_form('obs-bmi-newresult')

    expect(text.title).to end_with('to calculate BMI (calculated) > New result')
    expect(text.description).to start_with('Form item **BMI (calculated) > New result**')
    expect(text.description).not_to include('is a sample of 70 kg')
  end

  it 'takes the title elements of an item of another form from its expression, not from the overrides' do
    expect(text_in_another_form('cvdrisk-bmi-weight-decimal').title).to eq('Can populate value (Quantity) in Body mass index (BMI) > Weight')
  end

  it 'does not say that an item of another form is checked only for element presence or against pairs of results' do
    expect(text_in_another_form('1c1eea28-6c82-4b7b-aaa3-8655ce70f2fd').description).not_to include('Only element presence')
    expect(text_in_another_form('cvdrisk-totalhdlratio').description).not_to include('pairs of results')
  end

  it 'calls the test of an item of another form without the presence check and the sample answers of the health check' do
    presence, sampled = %w[1c1eea28-6c82-4b7b-aaa3-8655ce70f2fd obs-bmi-newresult].map do |link_id|
      SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCall.new(in_another_form(link_id)).call
    end

    expect(presence.method).to eq(:perform_populate_test)
    expect(sampled.argument).not_to have_key(:answers)
  end

  it 'stops generation when the health check no longer has a listed item, although another form has its linkId' do
    moved = items.map { |own| own.link_id == 'obs-bmi-newresult' ? in_another_form(own.link_id) : own }

    expect { described_class.new(items: moved, ig_resources:).texts }.to raise_error(/the health check does not have: obs-bmi-newresult/)
  end

  def description(link_id)
    texts.find { |text| text.item.link_id == link_id }.description
  end

  it 'describes an item by its label and section, what the form does with it and its FHIRPath expression' do
    expect(description('obs-weight-lastresult')).to eq(<<~MARKDOWN.chomp)
      Form item **Weight > Last result value**, in the Examination section.
      The form pre-fills it with this FHIRPath expression:

      ```
      %ObsBodyWeightValue
      ```

      The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.

      linkId: [`obs-weight-lastresult`](https://fhirpath-lab.com/FhirPath?expression=repeat%28item%29.where%28linkId%20%3D%20%27obs-weight-lastresult%27%29&resource=https%3A%2F%2Fsmartforms.csiro.au%2Fapi%2Ffhir%2FQuestionnaire%2FAboriginalTorresStraitIslanderHealthCheck) (opens the item in FHIRPath Lab)

      **Where it is defined**
      - Questionnaire: Aboriginal and Torres Strait Islander Health Check (`http://www.health.gov.au/assessments/mbs/715`)
      - Path: Examination > Weight > Last result value
      - linkId: `obs-weight-lastresult`
      - Defined by: the item's `initialExpression` extension
    MARKDOWN
  end

  it 'links the linkId of every item to that item in FHIRPath Lab' do
    expect(texts).to all(satisfy do |text|
      text.description.include?("linkId: [`#{text.item.link_id}`](https://fhirpath-lab.com/FhirPath?") &&
        text.description.include?("%27#{text.item.link_id}%27")
    end)
  end

  # The lines of a description's "Where it is defined" block, without its heading.
  def definition_lines(description)
    blocks = description.scan(/^\*\*Where it is defined\*\*\n((?:- .+(?:\n|\z))+)/).flatten
    expect(blocks.size).to eq(1), description
    blocks.first.lines(chomp: true)
  end

  # The value of the "Where it is defined" line that starts with `name`.
  def defined_value(description, name)
    lines = definition_lines(description).select { |line| line.start_with?("- #{name}: ") }
    expect(lines.size).to eq(1), description
    lines.first.delete_prefix("- #{name}: ")
  end

  def forms_holding(link_id)
    forms = ig_resources.get_resources_by_type('Questionnaire').map(&:to_hash)
    forms.select { |form| paths_to(link_id, form).any? }
  end

  def form_name(form)
    "#{form['title']} (`#{form['url']}`)"
  end

  # The items from the outermost down to each item with `link_id`.
  def paths_to(link_id, node)
    node.fetch('item', []).flat_map do |child|
      own = child['linkId'] == link_id ? [[child]] : []
      own + paths_to(link_id, child).map { |path| [child, *path] }
    end
  end

  it 'names the questionnaire that holds the item, by title and canonical URL, in every description' do
    expect(texts).to all(satisfy do |text|
      forms_holding(text.item.link_id).map { |form| form_name(form) }.include?(defined_value(text.description, 'Questionnaire'))
    end)
  end

  it 'gives the path to the item by the texts of its groups, without the groups that hold an instruction' do
    instruction = 'The tabled observations will display the most recent results available from the patient record. ' \
                  'New observations may be added.'
    under_instruction, others = texts.partition { |text| text.item.ancestors.include?(instruction) }

    expect(under_instruction.size).to eq(23)
    expect(others.size).to eq(78)
    expect(texts).to all(satisfy do |text|
      paths = forms_holding(text.item.link_id).flat_map { |form| paths_to(text.item.link_id, form) }
      written = paths.map { |path| (path.filter_map { |node| node['text'] } - [instruction]).join(' > ') }
      written.include?(defined_value(text.description, 'Path'))
    end)
  end

  it 'keeps a repeated group text in the path' do
    expect(defined_value(description('2fee2d51-7828-4178-b8c1-35edd32ba338'), 'Path'))
      .to eq('Patient details > Home address > Home address > Street address')
  end

  it 'gives a linkId that leads to the item at the path, in the questionnaire the description names' do
    link_ids = texts.map { |text| defined_value(text.description, 'linkId')[/\A`(.+)`\z/, 1] }

    expect(link_ids).to eq(texts.map { |text| text.item.link_id })
    expect(texts.zip(link_ids)).to all(satisfy do |text, link_id|
      named = forms_holding(link_id).select { |form| defined_value(text.description, 'Questionnaire') == form_name(form) }
      last_steps = named.flat_map { |form| paths_to(link_id, form) }.map { |path| path.last['text'] }
      last_steps.any? { |step| defined_value(text.description, 'Path').end_with?(" > #{step}") }
    end)
  end

  it 'names the extension of the item that its test is based on' do
    expect(texts).to all(satisfy do |text|
      extension = defined_value(text.description, 'Defined by')[/\Athe item's `(\w+)` extension\z/, 1]
      nodes = forms_holding(text.item.link_id).flat_map { |form| paths_to(text.item.link_id, form) }.map(&:last)
      nodes.flat_map { |node| node['extension'].to_a }.any? { |own| own['url'].end_with?("/sdc-questionnaire-#{extension}") }
    end)
    expect(texts.map { |text| defined_value(text.description, 'Defined by') }.tally).to eq(
      "the item's `initialExpression` extension" => 74, "the item's `calculatedExpression` extension" => 8,
      "the item's `enableWhenExpression` extension" => 3, "the item's `templateExtract` extension" => 16
    )
  end

  it 'says where an item of each extension is defined in four lines' do
    questionnaire = '- Questionnaire: Aboriginal and Torres Strait Islander Health Check (`http://www.health.gov.au/assessments/mbs/715`)'

    expect(definition_lines(description('01418489-1ec4-4c3b-b96a-7c14c3e21cfe'))).to eq(
      [questionnaire, '- Path: About the health check > Date of last completed health check',
       '- linkId: `01418489-1ec4-4c3b-b96a-7c14c3e21cfe`', "- Defined by: the item's `initialExpression` extension"]
    )
    expect(definition_lines(description('obs-bmi-newresult'))).to eq(
      [questionnaire, '- Path: Examination > BMI (calculated) > New result',
       '- linkId: `obs-bmi-newresult`', "- Defined by: the item's `calculatedExpression` extension"]
    )
    expect(definition_lines(description('96dc7c22-d003-459c-8a56-f6cd182fc077'))).to eq(
      [questionnaire, '- Path: Substance use, including tobacco > Smoking > Quit status',
       '- linkId: `96dc7c22-d003-459c-8a56-f6cd182fc077`', "- Defined by: the item's `enableWhenExpression` extension"]
    )
    expect(definition_lines(description('allergysummary'))).to eq(
      [questionnaire, '- Path: Allergies/adverse reactions > Adverse reaction risk summary > Recorded adverse reaction risks',
       '- linkId: `allergysummary`', "- Defined by: the item's `templateExtract` extension"]
    )
  end

  it 'holds the FHIRPath expression of every item the form fills or shows in a code block' do
    reading_texts = texts.select { |text| %i[populate calculate show].include?(text.item.kind) }

    expect(reading_texts.size).to eq(85)
    expect(reading_texts).to all(satisfy { |text| text.description.include?("```\n#{text.item.expression}\n```") })
  end

  it 'says where the form calculates an item or shows it' do
    expect(description('obs-bmi-lastresult')).to include('The form calculates it with this FHIRPath expression:')
    expect(description('96dc7c22-d003-459c-8a56-f6cd182fc077')).to include('The form shows it when this FHIRPath expression is true:')
  end

  it 'keeps every description to a few lines' do
    prose_lines = texts.to_h do |text|
      [text.item.link_id, text.description.split(/^```$.*?^```$/m).join.lines.count { |line| line.match?(/\S/) }]
    end

    expect(prose_lines.values.max).to be <= 10
  end

  it 'says an older result can pass only where the form reads the latest of a sorted search' do
    expect(description('cvdrisk-hba1c-mmol-decimal')).to include('it can pass on an older result')
    expect(description('17596726-34cf-4133-9960-7081e1d63558')).not_to include('older result')
  end

  it 'says the tests that pair two results check pairs of results of one patient, not each fetched result on its own' do
    paired = %w[obs-bmi-newresult obs-bmi-lastresult cvdrisk-totalhdlratio cvdrisk-bmi-height-decimal]
    descriptions = paired.map { |link_id| description(link_id) }

    expect(descriptions).to all(include(
                                  "\n\nThe test checks pairs of results of one patient, each pair on its own, so it can pass on an " \
                                  'older result where the form, which reads only the latest, would show nothing.'
                                ))
    expect(descriptions).to all(satisfy { |text| !text.include?('each fetched result on its own') })
    expect(description('cvdrisk-hba1c-mmol-decimal')).to include('The test checks each fetched result on its own')
  end

  it 'says the three diagnosis tests check only element presence, not the diagnosis code or the status filter' do
    diagnoses = %w[history-atrial-fibrillation-boolean 1c1eea28-6c82-4b7b-aaa3-8655ce70f2fd cvdrisk-diabetes-years-integer]
    note = "\n\nOnly element presence is checked, on a fetched problem: the test checks neither the diagnosis code " \
           "nor the form's filter on active and confirmed status."

    expect(diagnoses.map { |link_id| description(link_id) }).to all(include(note))
  end

  it 'says Sex assigned at birth checks only element presence, without the form filters on the extension' do
    expect(description('56ef44bb-3d1d-4972-aad1-834b69185d61')).to include(
      "\n\nOnly element presence is checked, on the Patient: the test does not apply the form's filters on the " \
      "extension's type and end date."
    )
  end

  it 'says the weight that BMI > New result is calculated from is a sample' do
    expect(description('obs-bmi-newresult')).to include('The weight typed into the form is a sample of 70 kg; the height comes from the server.')
  end

  it "says the resource a create or update test sends is a sample, not the form's own output" do
    writing_texts = texts.select { |text| %i[create update].include?(text.item.kind) }

    expect(writing_texts.size).to eq(16)
    expect(description('obs-weight-newresult')).to eq(<<~MARKDOWN.chomp)
      Form item **Weight > New result**, in the Examination section.
      The form creates a Body Weight from its answers.

      This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.

      linkId: [`obs-weight-newresult`](https://fhirpath-lab.com/FhirPath?expression=repeat%28item%29.where%28linkId%20%3D%20%27obs-weight-newresult%27%29&resource=https%3A%2F%2Fsmartforms.csiro.au%2Fapi%2Ffhir%2FQuestionnaire%2FAboriginalTorresStraitIslanderHealthCheck) (opens the item in FHIRPath Lab)

      **Where it is defined**
      - Questionnaire: Aboriginal and Torres Strait Islander Health Check (`http://www.health.gov.au/assessments/mbs/715`)
      - Path: Examination > Weight > New result
      - linkId: `obs-weight-newresult`
      - Defined by: the item's `templateExtract` extension
    MARKDOWN
    expect(description('allergysummary')).to include(
      "This test repeats the result of this group's FHIRPath Patch test. The patch that test sends is a sample from the " \
      "test kit's data or the Extra Transaction Bundle input, not the form's own output."
    )
    expect(writing_texts.map(&:description)).to all(include("is a sample from the test kit's data").and(include(", not the form's own output.")))
  end

  it 'names a created resource type that starts with a vowel with "an"' do
    expect(description('allergynew')).to include('The form creates an AllergyIntolerance from its answers.')
    expect(description('vaccinestoday')).to include('The form creates an Immunization from its answers.')
  end

  it 'stops generation when the extension type table holds an extension no form reads' do
    extension_types = SmartHealthChecksTestKit::QuestionnaireGenerator::ProfileElements::EXTENSION_TYPES.merge('birthPlace' => 'Address')

    expect { described_class.new(items:, ig_resources:, extension_types:).texts }
      .to raise_error(/Extension type table rows no form reads: birthPlace/)
  end
end
