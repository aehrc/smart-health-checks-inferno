# frozen_string_literal: true

require 'yaml'

RSpec.describe 'The v0.4.0 and v0.4.0-wip-forms suites in one kit' do
  let(:current_suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040') }
  let(:wip_suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040_wip_forms') }
  let(:shared_ids) do
    %w[smart_health_checks_v030_draft_teardown smart_health_checks_v030_draft_teardown_resources
       smart_health_checks_form_items_summary smart_health_checks_form_items_summary_checklist]
  end

  def ids(suite) = suite.all_descendants.map { |runnable| runnable.id.to_s }
  def own_ids(suite) = ids(suite).map { |id| id.split('-').last }

  def profiles_with(suite, test_module)
    profile_groups = suite.all_descendants.select { |runnable| runnable < Inferno::Entities::TestGroup && runnable.respond_to?(:metadata) }
    profile_groups.select { |group| group.all_descendants.any? { |test| test.include?(test_module) } }.map { |group| group.metadata.profile_url }
  end

  it 'keep the group and test IDs and titles of the v0.4.0 suite, in order, equal to the baseline' do
    baseline = YAML.load_file(File.expand_path('../fixtures/current_suite_outline_baseline.yml', __dir__))
    outline = current_suite.all_descendants.map { |runnable| { 'id' => runnable.id.to_s, 'title' => runnable.title } }

    expect(outline).to eq(baseline)
  end

  it 'hold only IDs with the WIP suite ID in the WIP suite, besides the shared groups and the two sub-group names' do
    expect(ids(wip_suite)).to all(start_with('smart_health_checks_v040_wip_forms-'))
    expect(own_ids(wip_suite).uniq.grep_v(/\Asmart_health_checks_v040_wip_forms_/))
      .to match_array(shared_ids + %w[fhir_api form_items])
  end

  it 'register no ID twice, and share only the teardown group' do
    expect(ids(current_suite) & ids(wip_suite)).to be_empty
    expect(own_ids(current_suite) & own_ids(wip_suite)).to match_array(shared_ids.grep(/teardown/))
  end

  it 'give the WIP suite the form item tests, the Form Items Summary and one completed-response search, for the health check only' do
    expect(SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS).to eq(%w[AboriginalTorresStraitIslanderHealthCheck])

    expect(own_ids(wip_suite).grep(/_form_item_/).size).to eq(101)
    expect(own_ids(wip_suite)).to include('smart_health_checks_form_items_summary')
    expect(own_ids(wip_suite).grep(/_latest_completed_/))
      .to eq(%w[smart_health_checks_v040_wip_forms_questionnaire_response_latest_completed_health_check_search_test])
  end

  %w[Create Update Patch Read Validation].each do |interaction|
    it "have #{interaction.downcase} tests for the same profiles" do
      test_module = InfernoSuiteGenerator.const_get("#{interaction}Test")
      current_profiles = profiles_with(current_suite, test_module)

      expect(current_profiles).not_to be_empty
      expect(profiles_with(wip_suite, test_module)).to match_array(current_profiles)
    end
  end

  it 'search in the WIP suite only for SHALL requirements, besides the completed-response search of the form' do
    searches, other_searches = wip_suite.all_descendants.select { |runnable| runnable.id.to_s.end_with?('_search_test') }
                                        .partition { |test| test.include?(InfernoSuiteGenerator::SearchTest) }
    expectations = searches.to_h do |test|
      required = test.metadata.searches.find { |search| search[:names].sort == test.properties.search_param_names.sort }
      [test.id, required&.fetch(:expectation)]
    end

    expect(expectations).not_to be_empty
    expect(expectations.reject { |_id, expectation| expectation == 'SHALL' }).to be_empty
    expect(other_searches.map(&:id)).to contain_exactly(end_with('_latest_completed_health_check_search_test'))
  end
end
