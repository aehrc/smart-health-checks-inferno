# frozen_string_literal: true

require 'inferno_suite_generator'
require 'fileutils'
require 'open3'
require 'stringio'
require 'tmpdir'
require 'yaml'
require_relative '../../lib/smart_health_checks_test_kit/populate_test'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/questionnaire_ids'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/latest_completed_health_check_search_test'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/repeat_result_test'

module QuestionnaireGeneratorSpec
  REPO_ROOT = File.expand_path('../..', __dir__)
  CONFIG_FILES = ['./config.basic.json', './config.040-wip-forms.json'].freeze
  SECOND_FORM_BUNDLE = File.join(REPO_ROOT, 'spec/fixtures/second_form_bundle.json')

  # Runs the suite generation of `rake smart_health_checks:generate` into `output_dir`, without the custom
  # generators when `custom` is false, and returns the generated v0.4.0-wip-forms folder. `questionnaire_ids` replaces
  # the kit's list; the IG then also holds the made-up second form.
  def self.generate_suite(output_dir, custom: true, questionnaire_ids: nil)
    RSpec::Mocks.with_temporary_scope do
      Dir.chdir(REPO_ROOT) do
        keeper = InfernoSuiteGenerator::Generator::GeneratorConfigKeeper.new(CONFIG_FILES)
        main_file = File.join(output_dir, 'main.rb')
        File.write(main_file, '')
        RSpec::Mocks.allow_message(keeper, :result_folder).and_return(output_dir)
        RSpec::Mocks.allow_message(keeper, :main_file_path).and_return(main_file)
        configure(keeper, custom, questionnaire_ids)
        RSpec::Mocks.allow_message(InfernoSuiteGenerator::Generator::GeneratorConfigKeeper, :new).and_return(keeper)
        quietly { InfernoSuiteGenerator::Generator.generate(CONFIG_FILES) }
      end
    end
    File.join(output_dir, 'v0.4.0-wip-forms')
  end

  def self.configure(keeper, custom, questionnaire_ids)
    RSpec::Mocks.allow_message(keeper, :custom_generators).and_return([]) unless custom
    return unless questionnaire_ids

    RSpec::Mocks::ConstantMutator.stub('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', questionnaire_ids)
    json_paths = [*keeper.extra_json_paths, SECOND_FORM_BUNDLE]
    RSpec::Mocks.allow_message(keeper, :extra_json_paths).and_return(json_paths)
  end

  def self.quietly
    stdout = $stdout
    stderr = $stderr
    $stdout = $stderr = StringIO.new
    yield
  ensure
    $stdout = stdout
    $stderr = stderr
  end

  def self.generated
    # The generated tests reach the kit's run-time modules by relative path, which /tmp's symlink would break.
    @generated ||= {
      with: generate_suite(generated_folder_of_linked_kit),
      without: generate_suite(File.realpath(Dir.mktmpdir('shc-without-generator')), custom: false)
    }
  end

  # The second form comes first by default, as the health check's tests must not depend on its place in the list.
  SECOND_FORM_FIRST = %w[MadeUpSecondForm AboriginalTorresStraitIslanderHealthCheck].freeze

  def self.generated_with_second_form(questionnaire_ids = SECOND_FORM_FIRST)
    @generated_with_second_form ||= {}
    @generated_with_second_form[questionnaire_ids] ||= generate_suite(generated_folder_of_linked_kit, questionnaire_ids:)
  end

  # The generated suite file requires the kit's own files by their place relative to the generated folder.
  def self.generated_folder_of_linked_kit
    linked_kit = File.realpath(Dir.mktmpdir('shc-with-generator'))
    (@linked_kits ||= []) << linked_kit
    kit_files = Dir.glob(File.join(REPO_ROOT, 'lib/smart_health_checks_test_kit/*'))
    FileUtils.ln_s(kit_files.reject { |path| File.basename(path) == 'generated' }, linked_kit)
    File.join(linked_kit, 'generated').tap { |folder| Dir.mkdir(folder) }
  end

  # The sub-groups, form item tests, search test and empty Form Items Summary of the generated suite in `suite_dir`.
  def self.outline(suite_dir)
    output, errors, status = Open3.capture3({ 'APP_ENV' => 'test' }, 'bundle', 'exec', 'ruby',
                                            'spec/support/generated_suite_outline.rb', suite_dir, chdir: REPO_ROOT)
    raise errors unless status.success?

    YAML.safe_load(output)
  end

  def self.remove_generated
    FileUtils.rm_rf([*@linked_kits, @generated && File.dirname(@generated[:without])].compact)
    @generated = @generated_with_second_form = @linked_kits = nil
  end
end

RSpec.describe 'The SHC questionnaire item test generator' do
  after(:context) do
    QuestionnaireGeneratorSpec.remove_generated
  end

  def group_test_ids(suite_dir, group_file)
    File.read(File.join(suite_dir, group_file)).scan(/^\s*test from: :(\w+)/).flatten
  end

  def group_test_files(suite_dir, group_file)
    File.read(File.join(suite_dir, group_file)).scan(/^require_relative '([^']+)'/).flatten
        .map { |path| File.join(suite_dir, "#{path}.rb") }
  end

  def group_files
    Dir.children(QuestionnaireGeneratorSpec.generated[:without]).grep(/_group\.rb\z/).sort
  end

  # The tests the SHC generator adds to a group, in the group's order.
  def added_tests(group_file)
    own_count = group_test_files(QuestionnaireGeneratorSpec.generated[:without], group_file).size
    group_test_files(QuestionnaireGeneratorSpec.generated[:with], group_file).drop(own_count).map { |path| load_test(path) }
  end

  def load_test(path)
    load path
    SmartHealthChecksTestKit::SmartHealthChecksV040_WIP_FORMS.const_get(File.read(path)[/class (\w+) < Inferno::Test/, 1])
  end

  def completed_search_path(suite_dir, name)
    File.join(suite_dir, "questionnaire_response/questionnaire_response_latest_completed_#{name}_search_test.rb")
  end

  def completed_search(suite_dir, name)
    load_test(completed_search_path(suite_dir, name))
  end

  # The canonical URL the generated search test passes to its run-time module.
  def searched_questionnaire(search)
    searched = nil
    instance = search.new(scratch: {})
    instance.define_singleton_method(:perform_latest_completed_health_check_search) { |questionnaire:| searched = questionnaire }
    instance.instance_eval(&search.block)
    searched
  end

  it "lists each group's questionnaire tests after all of the group's own tests" do
    groups_with_added_tests = group_files.select do |group_file|
      own = group_test_ids(QuestionnaireGeneratorSpec.generated[:without], group_file)
      all = group_test_ids(QuestionnaireGeneratorSpec.generated[:with], group_file)

      expect(all.first(own.size)).to eq(own), group_file
      all.size > own.size
    end

    expect(groups_with_added_tests).to include('patient_group.rb', 'shc_body_weight_group.rb', 'questionnaire_response_group.rb')
  end

  context 'with only the health check listed' do
    let(:baseline) { YAML.load_file(File.join(QuestionnaireGeneratorSpec::REPO_ROOT, 'spec/fixtures/form_item_tests_baseline.yml')) }
    let(:outline) { QuestionnaireGeneratorSpec.outline(QuestionnaireGeneratorSpec.generated[:with]) }

    it 'keeps the ids, titles and file names of the 101 form item tests, the sub-groups, the search test and the summary text' do
      expect(outline['groups'].sum { |group| group['form_items'].size }).to eq(101)
      expect(outline['summary']).to include('| ⬜ | Name | 1.1.2.01 |')
      expect(outline).to eq(baseline)
    end

    it 'names no other questionnaire as the place where an item is defined' do
      paths = Dir.glob(File.join(QuestionnaireGeneratorSpec.generated[:with], '*', '*_form_item_*_test.rb'))
      questionnaires = paths.flat_map { |path| File.read(path).scan(/^- Questionnaire: .+$/) }

      expect(questionnaires.tally).to eq(
        '- Questionnaire: Aboriginal and Torres Strait Islander Health Check \\(`http://www.health.gov.au/assessments/mbs/715`\\)' => 101
      )
    end
  end

  context 'with a second form listed that shares a linkId and a label with the health check' do
    let(:baseline) { YAML.load_file(File.join(QuestionnaireGeneratorSpec::REPO_ROOT, 'spec/fixtures/form_item_tests_baseline.yml')) }
    let(:outline) { QuestionnaireGeneratorSpec.outline(QuestionnaireGeneratorSpec.generated_with_second_form) }
    let(:form_item_tests) { outline['groups'].flat_map { |group| group['form_items'] } }

    it "gives the second form's items their own tests, with its ID in the test id and file name and its item text in the title" do
      expect(form_item_tests.select { |test| test['id'].include?('made_up_second_form') }).to eq(
        [{ 'id' => 'smart_health_checks_v040_wip_forms_patient_form_item_made_up_second_form_has_no_permanent_home_test',
           'title' => 'Can populate noFixedAddress (boolean) in Has no permanent home',
           'file_name' => 'patient_form_item_made_up_second_form_has_no_permanent_home_test.rb' },
         { 'id' => 'smart_health_checks_v040_wip_forms_patient_form_item_made_up_second_form_date_of_birth_test',
           'title' => 'Can populate birthDate (date) in Date of birth',
           'file_name' => 'patient_form_item_made_up_second_form_date_of_birth_test.rb' }]
      )
    end

    it "keeps the ids, titles, file names and order of the health check's tests" do
      health_check_tests = form_item_tests.reject { |test| test['id'].include?('made_up_second_form') }

      expect(health_check_tests).to eq(baseline['groups'].flat_map { |group| group['form_items'] })
    end

    it 'puts the form item tests of every group in one sub-group per form that has a test there, in list order' do
      health_check = ['form_items_aboriginal_torres_strait_islander_health_check',
                      'Aboriginal and Torres Strait Islander Health Check']
      forms = outline['groups'].to_h { |group| [group['id'], group['forms'].to_a.map { |form| form.values_at('id', 'title') }] }

      expect(forms.size).to eq(15)
      expect(forms.delete('smart_health_checks_v040_wip_forms_patient')).to eq([['form_items_made_up_second_form', 'Made-up Second Form'], health_check])
      expect(forms.values).to all(eq([health_check]))
    end

    it "holds each form item test in its own form's sub-group, and none beside the sub-groups" do
      outline['groups'].each do |group|
        ids = group['form_items'].map { |test| test['id'] }
        second_form_ids, health_check_ids = ids.partition { |id| id.include?('made_up_second_form') }

        expect(group['forms'].to_h { |form| [form['id'], form['tests']] }).to eq(
          { 'form_items_made_up_second_form' => second_form_ids,
            'form_items_aboriginal_torres_strait_islander_health_check' => health_check_ids }.reject { |_id, tests| tests.empty? }
        ), group['id']
      end
    end

    it "names the health check only in the description of the health check's own sub-group" do
      in_health_check, elsewhere = outline['groups'].flat_map { |group| [group, *group['forms']] }
                                                    .partition { |described| described['id'].end_with?('_islander_health_check') }

      expect(in_health_check.map { |form| form['description'] }.uniq).to eq(
        ['Tests that check whether the data fetched above can fill each health check form item. They send no requests, ' \
         'except the create and update items, which repeat the result of the test above.']
      )
      form_items = 'Tests that check whether the data fetched above can fill each form item. They send no requests, ' \
                   'except the create and update items, which repeat the result of the test above.'
      second_form = 'An example form that is not part of the Smart Health Checks IG. It shows how the suite presents a second Questionnaire.'
      expect(elsewhere.map { |described| described['description'] }.uniq).to contain_exactly(form_items, "#{second_form} #{form_items}")
    end

    it 'puts and numbers the health check first when the list does' do
      listed = %w[AboriginalTorresStraitIslanderHealthCheck MadeUpSecondForm]
      outline = QuestionnaireGeneratorSpec.outline(QuestionnaireGeneratorSpec.generated_with_second_form(listed))
      patient = outline['groups'].find { |group| group['id'] == 'smart_health_checks_v040_wip_forms_patient' }

      expect(patient['forms'].map { |form| form['id'] }).to eq(
        %w[form_items_aboriginal_torres_strait_islander_health_check form_items_made_up_second_form]
      )
      expect(outline['summary']).to include('| ⬜ | Name | 1.1.2.1.01 |', '| ⬜ | Has no permanent home | 1.1.2.2.01 |')
      expect(outline['summary'].scan(/^### .+$/)).to eq(['### Aboriginal and Torres Strait Islander Health Check', '### Made-up Second Form'])
    end

    it 'gives each form its own part of the summary, with a label that both forms have on a row in each' do
      legend, second_form, health_check = outline['summary'].split(/^### /)

      expect(legend).to start_with('✅ works').and(satisfy { |text| !text.include?('form items work') })
      expect(second_form).to start_with("Made-up Second Form\n\n**0 of 2** form items work")
      expect(health_check).to start_with("Aboriginal and Torres Strait Islander Health Check\n\n**0 of 101** form items work")
      expect([second_form, health_check]).to all(include('| Date of birth |'))
    end

    it 'makes the shared item optional for the health check only' do
      optional = %w[home_address_no_fixed_address made_up_second_form_has_no_permanent_home].select do |name|
        path = File.join(QuestionnaireGeneratorSpec.generated_with_second_form, "patient/patient_form_item_#{name}_test.rb")
        File.read(path).match?(/^\s*optional$/)
      end

      expect(optional).to eq(['home_address_no_fixed_address'])
    end

    it 'links an item of the second form to that form, and names it as the place where the item is defined' do
      path = 'patient/patient_form_item_made_up_second_form_has_no_permanent_home_test.rb'
      description = load_test(File.join(QuestionnaireGeneratorSpec.generated_with_second_form, path)).description

      expect(description).to include(
        'linkId: [`311d83bb-f22e-4f60-9b50-b6e38dd2059b`](https://fhirpath-lab.com/FhirPath?expression=repeat%28item%29.where%28linkId' \
        '%20%3D%20%27311d83bb-f22e-4f60-9b50-b6e38dd2059b%27%29&resource=https%3A%2F%2Fsmartforms.csiro.au%2Fapi%2Ffhir' \
        '%2FQuestionnaire%2FMadeUpSecondForm)'
      )
      expect(description).to include('- Questionnaire: Made-up Second Form (`https://example.org/fhir/Questionnaire/made-up-second-form`)')
    end

    it "ends the QuestionnaireResponse group's FHIR API with one optional completed-response search test per form, in list order" do
      suite_dir = QuestionnaireGeneratorSpec.generated_with_second_form
      fhir_api = File.read(File.join(suite_dir, 'questionnaire_response_group.rb'))[/id :fhir_api$.*?^      end$/m]
      prefix = 'smart_health_checks_v040_wip_forms_questionnaire_response_latest_completed'

      expect(fhir_api.scan(/test from: :(\w+)/).flatten.last(2)).to eq(
        ["#{prefix}_made_up_second_form_search_test", "#{prefix}_health_check_search_test"]
      )
      expect(outline['search_tests']).to eq(["#{prefix}_made_up_second_form_search_test", *baseline['search_tests']])
      searches = %w[made_up_second_form health_check].map { |name| completed_search(suite_dir, name) }
      expect(searches).to all(be_optional)
    end

    it "searches for the second form's responses by its canonical URL, and names that form in the title and description" do
      search = completed_search(QuestionnaireGeneratorSpec.generated_with_second_form, 'made_up_second_form')

      expect(searched_questionnaire(search)).to eq('https://example.org/fhir/Questionnaire/made-up-second-form')
      expect(search.title).to eq(
        'Server returns completed Made-up Second Form responses for QuestionnaireResponse search by patient + questionnaire + status'
      )
      expect(search.description).to include('Made-up Second Form', '`questionnaire=https://example.org/fhir/Questionnaire/made-up-second-form`')
      expect(search.description).not_to match(/health check/i)
    end

    it "writes the health check's search test as when it is the only listed form" do
      alone, together = [QuestionnaireGeneratorSpec.generated[:with], QuestionnaireGeneratorSpec.generated_with_second_form]
                        .map { |suite_dir| File.read(completed_search_path(suite_dir, 'health_check')) }

      expect(together).to eq(alone)
      expect(searched_questionnaire(completed_search(QuestionnaireGeneratorSpec.generated[:with], 'health_check')))
        .to eq('http://www.health.gov.au/assessments/mbs/715')
    end

    it "writes the health check's test files as when it is the only listed form" do
      alone, together = [QuestionnaireGeneratorSpec.generated[:with], QuestionnaireGeneratorSpec.generated_with_second_form].map do |suite_dir|
        paths = Dir.glob(File.join(suite_dir, '*/*_form_item_*_test.rb')).reject { |path| path.include?('made_up_second_form') }
        paths.to_h { |path| [File.basename(path), File.read(path)] }
      end

      expect(alone.size).to eq(101)
      expect(together).to eq(alone)
    end
  end

  it 'adds 4 populate tests and 1 create test to the Body Weight group' do
    tests = added_tests('shc_body_weight_group.rb')

    expect(tests.count { |test| test.include?(SmartHealthChecksTestKit::PopulateTest) }).to eq(4)
    expect(tests.count { |test| test.include?(SmartHealthChecksTestKit::RepeatResultTest) }).to eq(1)
    expect(tests.size).to eq(5)
  end

  it 'adds the patient + questionnaire + status search before the two QuestionnaireResponse populate tests' do
    search, *populate = added_tests('questionnaire_response_group.rb')
    scratch = {}
    search.new(scratch:).scratch_resources

    expect(search).to include(SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest)
    expect(search.inputs).to include(:patient_ids)
    expect(scratch).to have_key(:questionnaire_response_resources)
    expect(populate.map(&:title)).to contain_exactly(
      'Can populate status (code) in Health check already in progress?',
      'Can populate authored (dateTime) in Date of last completed health check'
    )
  end

  it 'makes optional exactly the four tests of elements the Patient profile does not mark Must Support, and the search' do
    optional = group_files.flat_map { |group_file| added_tests(group_file) }.select(&:optional?)

    expect(optional.map(&:title)).to contain_exactly(
      'Can populate noFixedAddress (boolean) in Home address > No fixed address',
      'Can populate identifier.value (string) in Medicare number > Number',
      'Can populate identifier.value (string) in Medicare number > Reference number',
      'Can populate identifier.period.end (dateTime) in Medicare number > Expiry',
      'Server returns completed health checks for QuestionnaireResponse search by patient + questionnaire + status'
    )
  end

  it 'stops `rake smart_health_checks:generate` with a non-zero exit when the questionnaire item catalogue raises' do
    Dir.mktmpdir('shc-failing-generation') do |output_dir|
      preload = File.join(output_dir, 'raising_catalogue.rb')
      File.write(preload, <<~RUBY)
        require 'inferno_suite_generator'
        require '#{QuestionnaireGeneratorSpec::REPO_ROOT}/lib/smart_health_checks_test_kit/questionnaire_generator/item_catalogue'

        SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue.prepend(Module.new do
          def items = raise('catalogue failed on purpose')
        end)
        InfernoSuiteGenerator::Generator::GeneratorConfigKeeper.prepend(Module.new do
          def result_folder = '#{output_dir}/generated/'
          def main_file_path = '#{output_dir}/main.rb'
        end)
      RUBY
      File.write(File.join(output_dir, 'main.rb'), '')

      output, status = Open3.capture2e({ 'RUBYOPT' => "-r#{preload}" }, 'bundle', 'exec', 'rake', 'smart_health_checks:generate',
                                       chdir: QuestionnaireGeneratorSpec::REPO_ROOT)

      expect(status.exitstatus).not_to eq(0)
      expect(output).to include('catalogue failed on purpose')
    end
  end

  it 'writes the same group files as the stock group template when the custom generators are off' do
    Dir.mktmpdir('shc-stock-generation') do |output_dir|
      preload = File.join(output_dir, 'stock_generation.rb')
      File.write(preload, <<~RUBY)
        require 'inferno_suite_generator'

        InfernoSuiteGenerator::Generator::GeneratorConfigKeeper.prepend(Module.new do
          def result_folder = '#{output_dir}/generated/'
          def main_file_path = '#{output_dir}/main.rb'
          def custom_generators = []
        end)
      RUBY
      File.write(File.join(output_dir, 'main.rb'), '')

      generate = "InfernoSuiteGenerator::Generator.generate(#{QuestionnaireGeneratorSpec::CONFIG_FILES})"
      output, status = Open3.capture2e({ 'RUBYOPT' => "-r#{preload}" }, 'bundle', 'exec', 'ruby', '-e', generate,
                                       chdir: QuestionnaireGeneratorSpec::REPO_ROOT)

      expect(status.exitstatus).to eq(0), output
      group_files.each do |group_file|
        expect(File.read(File.join(QuestionnaireGeneratorSpec.generated[:without], group_file)))
          .to eq(File.read(File.join(output_dir, 'generated/v0.4.0-wip-forms', group_file))), group_file
      end
    end
  end

  def added_test(group_file, title)
    added_tests(group_file).find { |test| test.title == title } or raise "No test #{title.inspect} in #{group_file}"
  end

  # The test id the generated test passes to `repeat_result_of`.
  def repeated_test_id(test)
    repeated = nil
    instance = test.new(scratch: {})
    instance.define_singleton_method(:repeat_result_of) { |test_id| repeated = test_id }
    instance.instance_eval(&test.block)
    repeated
  end

  {
    'shc_body_weight_group.rb' => ['Can create Body Weight from Weight > New result',
                                   'smart_health_checks_v040_wip_forms_shc_body_weight_create_test'],
    'condition_group.rb' => ['Can update Condition from Recorded problems/diagnoses',
                             'smart_health_checks_v040_wip_forms_condition_fhirpath_json_patch_test']
  }.each do |group_file, (title, source_test_id)|
    it "makes '#{title}' repeat the result of its group's own #{source_test_id}" do
      test = added_test(group_file, title)

      expect(test).to include(SmartHealthChecksTestKit::RepeatResultTest)
      expect(group_test_ids(QuestionnaireGeneratorSpec.generated[:without], group_file)).to include(source_test_id)
      expect(repeated_test_id(test)).to eq(source_test_id.to_sym)
    end
  end

  it 'calls perform_show_test from the three Smoking Status tests of items the form shows, and from no other test' do
    calling = Dir.glob(File.join(QuestionnaireGeneratorSpec.generated[:with], '**', '*.rb'))
                 .select { |path| File.read(path).include?('perform_show_test') }

    expect(calling.map { |path| File.basename(path) }).to contain_exactly(
      'shc_smoking_status_form_item_quit_status_test.rb',
      'shc_smoking_status_form_item_how_many_test.rb',
      'shc_smoking_status_form_item_how_long_as_a_smoker_test.rb'
    )
  end

  context 'when a generated populate test runs on the resources its groups fetched', :runnable do
    let(:suite_id) { 'smart_health_checks_v040_wip_forms' }
    let(:recent) { (Date.today - 30).iso8601 }
    let(:tests_repo) { Inferno::Repositories::Tests.new }

    def run_generated(test, scratch)
      inserted = tests_repo.find(test.id).nil?
      tests_repo.insert(test) if inserted
      run(test, {}, scratch)
    ensure
      tests_repo.remove(test) if inserted
    end

    def observation(code, system: 'http://loinc.org', patient: 'pat-1', status: 'final', **elements)
      FHIR::Observation.new(status:, code: { coding: [{ system:, code: }] },
                            subject: { reference: "Patient/#{patient}" }, effectiveDateTime: recent, **elements)
    end

    def quantity(value, unit)
      { value:, unit:, system: 'http://unitsofmeasure.org', code: unit }
    end

    it 'passes Weight > Last result value from a fetched Body Weight in kg' do
      test = added_test('shc_body_weight_group.rb', 'Can populate value (Quantity) in Weight > Last result value')
      weight = observation('29463-7', valueQuantity: quantity(70, 'kg'))

      result = run_generated(test, { shc_body_weight_resources: { all: [weight] } })

      expect(result.result).to eq('pass'), result.result_message
    end

    it 'passes CVD risk > Systolic blood pressure from a recent blood pressure, with no sitting blood pressure query bound' do
      test = added_test('shc_blood_pressure_group.rb',
                        'Can populate component:SystolicBP.value (Quantity) and effective (dateTime) in CVD risk > Systolic blood pressure')
      blood_pressure = observation('85354-9', component: [
                                     { code: { coding: [{ system: 'http://snomed.info/sct', code: '271649006' }] },
                                       valueQuantity: quantity(120, 'mm[Hg]') }
                                   ])

      result = run_generated(test, { shc_blood_pressure_resources: { all: [blood_pressure] } })

      expect(result.result).to eq('pass'), result.result_message
    end

    it 'passes the cholesterol ratio from a Total and an HDL Cholesterol of one patient' do
      test = added_test('shc_pathology_result_group.rb',
                        'Can use value (Quantity) to calculate Cholesterol > Ratio of total cholesterol to HDL cholesterol')
      results = [observation('14647-2', valueQuantity: quantity(5.2, 'mmol/L')),
                 observation('14646-4', valueQuantity: quantity(1.3, 'mmol/L'))]

      result = run_generated(test, { shc_pathology_result_resources: { all: results } })

      expect(result.result).to eq('pass'), result.result_message
      expect(result.result_message).to include('gives 4')
    end

    it 'skips the cholesterol ratio, without naming its own group as one to run first, when the group fetched nothing' do
      test = added_test('shc_pathology_result_group.rb',
                        'Can use value (Quantity) to calculate Cholesterol > Ratio of total cholesterol to HDL cholesterol')

      result = run_generated(test, {})

      expect(result.result).to eq('skip')
      expect(result.result_message).to start_with('No Observation resources matching the form')
      expect(result.result_message).not_to include('Observation Pathology Result group')
    end

    it 'passes BMI > New result from an adult height with the sample weight of 70 kg' do
      test = added_test('shc_body_height_group.rb',
                        'Can use Patient.birthDate (date), value (Quantity) and effective (dateTime) to calculate BMI > New result')
      height = observation('8302-2', valueQuantity: quantity(170, 'cm'))

      result = run_generated(test, { shc_body_height_resources: { all: [height] },
                                     patient_resources: { all: [FHIR::Patient.new(id: 'pat-1', birthDate: '1980-01-01')] } })

      expect(result.result).to eq('pass'), result.result_message
      expect(result.result_message).to include('gives 24.2')
    end

    it 'passes Diabetes from a fetched problem with a code, checking only element presence' do
      test = added_test('condition_group.rb', 'Can populate code (CodeableConcept) in Diabetes')
      problem = FHIR::Condition.new(
        category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-category', code: 'problem-list-item' }] }],
        code: { coding: [{ system: 'http://snomed.info/sct', code: '195967001' }] }
      )

      result = run_generated(test, { condition_resources: { all: [problem] } })

      expect(result.result).to eq('pass'), result.result_message
    end

    {
      'in-progress' => 'true',
      'completed' => 'false'
    }.each do |status, value|
      it "passes Health check already in progress? from a latest health check #{status}, where the form gives #{value}" do
        test = added_test('questionnaire_response_group.rb', 'Can populate status (code) in Health check already in progress?')
        health_check = FHIR::QuestionnaireResponse.new(questionnaire: 'http://www.health.gov.au/assessments/mbs/715', status:,
                                                       subject: { reference: 'Patient/pat-1' }, authored: recent)

        result = run_generated(test, { questionnaire_response_resources: { all: [health_check] } })

        expect(result.result).to eq('pass'), result.result_message
      end
    end

    context 'with the three Smoking Status items the form shows' do
      let(:snomed) { 'http://snomed.info/sct' }

      def smoking_status(status: 'final', **elements)
        observation('1747861000168109', system: 'http://snomed.info/sct', status:, **elements)
      end

      def smoking_status_coded(code, system: snomed, status: 'final')
        smoking_status(status:, valueCodeableConcept: { coding: [{ system:, code: }] })
      end

      def run_show_test(title, resources)
        test = added_test('shc_smoking_status_group.rb', "Can use value (CodeableConcept) to show #{title}")
        run_generated(test, { shc_smoking_status_resources: { all: resources } })
      end

      def expect_unshown_skip(result, count: 1)
        expect(result.result).to eq('skip'), result.result_message
        expect(result.result_message).to match(
          /\ANone of the #{count} matching Observation resources can show this item: the form's condition `%ObsTobaccoSmokingStatusValue\.exists\(.+\)` is not true for any of them\.\z/
        )
        expect(result.result_message).not_to include('gives no value')
      end

      ['Quit status', 'How many?', 'How long as a smoker?'].each do |title|
        it "skips #{title}, saying the form's condition is not true, when the only Smoking Status has no value" do
          expect_unshown_skip(run_show_test(title, [smoking_status]))
        end

        it "skips #{title} when the only Smoking Status is a final SNOMED non-smoker value" do
          expect_unshown_skip(run_show_test(title, [smoking_status_coded('266919005')]))
        end

        it "passes #{title} from a final Smoking Status with the SNOMED smoker value 8517006" do
          result = run_show_test(title, [smoking_status_coded('266919005'), smoking_status_coded('8517006')])

          expect(result.result).to eq('pass'), result.result_message
        end

        it "skips #{title} when the only Smoking Status with the smoker value 8517006 is entered in error" do
          expect_unshown_skip(run_show_test(title, [smoking_status_coded('8517006', status: 'entered-in-error')]))
        end

        it "skips #{title} when the smoker value 8517006 of the only final Smoking Status is not a SNOMED coding" do
          expect_unshown_skip(run_show_test(title, [smoking_status_coded('8517006', system: 'http://example.org/smoking')]))
        end

        it "skips #{title} when the value of the only final Smoking Status is text only" do
          expect_unshown_skip(run_show_test(title, [smoking_status(valueCodeableConcept: { text: 'Smoker' })]))
        end

        it "skips #{title} saying no resource matches when no fetched Observation fits the form's query" do
          result = run_show_test(title, [observation('72166-2', valueCodeableConcept: { coding: [{ system: snomed, code: '8517006' }] })])

          expect(result.result).to eq('skip')
          expect(result.result_message).to eq("No Observation resources matching the form's query " \
                                              '`Observation?code=1747861000168109&_sort=-date&patient={{%patient.id}}` ' \
                                              "were found in this group's earlier search results.")
        end
      end

      ['How many?', 'How long as a smoker?'].each do |title|
        it "passes #{title} from a final Smoking Status with the SNOMED ex-smoker value 77176002" do
          result = run_show_test(title, [smoking_status_coded('77176002')])

          expect(result.result).to eq('pass'), result.result_message
        end
      end
    end
  end
end
