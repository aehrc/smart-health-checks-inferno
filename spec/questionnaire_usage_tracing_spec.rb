# frozen_string_literal: true

require 'json'

RSpec.describe 'Questionnaire usage tracing' do
  let(:repo_root) { File.expand_path('..', __dir__) }

  it 'is turned off in config.basic.json' do
    config = JSON.parse(File.read(File.join(repo_root, 'config.basic.json')))

    expect(config.dig('configs', 'generic', 'questionnaire_usage_tracing')).to be(false)
  end

  it 'leaves no "Used in questionnaires" text in the generated v0.4.0-wip-forms suite' do
    generated_files = Dir.glob(File.join(repo_root, 'lib/smart_health_checks_test_kit/generated/v0.4.0-wip-forms/**/*')).select { |path| File.file?(path) }
    traced_files = generated_files.select { |path| File.read(path).include?('Used in questionnaires') }

    expect(generated_files).not_to be_empty
    expect(traced_files.map { |path| path.delete_prefix("#{repo_root}/") }).to be_empty
  end

  describe 'of the MBS 715 health check in the v0.4.0 IG' do
    let(:health_check_url) { 'http://www.health.gov.au/assessments/mbs/715' }

    def questionnaire_usage_sources
      require 'inferno_suite_generator'
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(repo_root) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040-wip-forms.json']))
        ig_resources = generator::IGLoader.new(nil).load
        groups = generator::IGMetadataExtractor.new(ig_resources).extract.ordered_groups.compact
        InfernoSuiteGenerator::QuestionnaireUsage.sources(ig_resources:, groups:)
      end
    end

    def item_uses_of_the_patient_launch_context
      questionnaire_usage_sources.select { |source| source.form.url == health_check_url && source.name == 'patient' }
                                 .flat_map(&:item_uses)
    end

    it 'traces the street address inside the repeating Home address group' do
      street_address = item_uses_of_the_patient_launch_context.find do |use|
        use.link_id == '2fee2d51-7828-4178-b8c1-35edd32ba338'
      end

      expect(street_address).to have_attributes(text: 'Street address', reads: include('address.line'))
    end
  end
end
