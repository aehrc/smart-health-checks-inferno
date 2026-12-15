# frozen_string_literal: true

require 'inferno_suite_generator'
require 'stringio'
require 'tmpdir'
require_relative '../../lib/smart_health_checks_test_kit/populate_test'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/repeat_result_test'

module QuestionnaireGeneratorSpec
  REPO_ROOT = File.expand_path('../..', __dir__)
  CONFIG_FILES = ['./config.basic.json', './config.040.json'].freeze
end

RSpec.describe 'The SHC questionnaire item test generator' do
  # Runs the suite generation of `rake smart_health_checks:generate` into `output_dir`, without the custom
  # generators when `custom` is false, and returns the generated v0.4.0 folder.
  def self.generate_suite(output_dir, custom: true)
    RSpec::Mocks.with_temporary_scope do
      Dir.chdir(QuestionnaireGeneratorSpec::REPO_ROOT) do
        config_files = QuestionnaireGeneratorSpec::CONFIG_FILES
        keeper = InfernoSuiteGenerator::Generator::GeneratorConfigKeeper.new(config_files)
        main_file = File.join(output_dir, 'main.rb')
        File.write(main_file, '')
        RSpec::Mocks.allow_message(keeper, :result_folder).and_return(output_dir)
        RSpec::Mocks.allow_message(keeper, :main_file_path).and_return(main_file)
        RSpec::Mocks.allow_message(keeper, :custom_generators).and_return([]) unless custom
        RSpec::Mocks.allow_message(InfernoSuiteGenerator::Generator::GeneratorConfigKeeper, :new).and_return(keeper)
        quietly { InfernoSuiteGenerator::Generator.generate(config_files) }
      end
    end
    File.join(output_dir, 'v0.4.0')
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
      with: generate_suite(File.realpath(Dir.mktmpdir('shc-with-generator'))),
      without: generate_suite(File.realpath(Dir.mktmpdir('shc-without-generator')), custom: false)
    }
  end

  def group_test_ids(suite_dir, group_file)
    File.read(File.join(suite_dir, group_file)).scan(/^\s*test from: :(\w+)/).flatten
  end

  def group_test_files(suite_dir, group_file)
    File.read(File.join(suite_dir, group_file)).scan(/^require_relative '([^']+)'/).flatten
        .map { |path| File.join(suite_dir, "#{path}.rb") }
  end

  def group_files
    Dir.children(self.class.generated[:without]).grep(/_group\.rb\z/).sort
  end

  # The tests the SHC generator adds to a group, in the group's order.
  def added_tests(group_file)
    own_count = group_test_files(self.class.generated[:without], group_file).size
    group_test_files(self.class.generated[:with], group_file).drop(own_count).map { |path| load_test(path) }
  end

  def load_test(path)
    load path
    SmartHealthChecksTestKit::SmartHealthChecksV040.const_get(File.read(path)[/class (\w+) < Inferno::Test/, 1])
  end

  it "lists each group's questionnaire tests after all of the group's own tests" do
    groups_with_added_tests = group_files.select do |group_file|
      own = group_test_ids(self.class.generated[:without], group_file)
      all = group_test_ids(self.class.generated[:with], group_file)

      expect(all.first(own.size)).to eq(own), group_file
      all.size > own.size
    end

    expect(groups_with_added_tests).to include('patient_group.rb', 'shc_body_weight_group.rb', 'questionnaire_response_group.rb')
  end

  it 'adds 4 populate tests and 1 create test to the Body Weight group' do
    tests = added_tests('shc_body_weight_group.rb')

    expect(tests.count { |test| test.include?(SmartHealthChecksTestKit::PopulateTest) }).to eq(4)
    expect(tests.count { |test| test.include?(SmartHealthChecksTestKit::RepeatResultTest) }).to eq(1)
    expect(tests.size).to eq(5)
  end
end
