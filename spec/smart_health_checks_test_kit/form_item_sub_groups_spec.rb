# frozen_string_literal: true

require 'digest'

RSpec.describe 'The FHIR API and Form items sub-groups of the generated suite' do
  let(:suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040_wip_forms') }
  let(:mixed_groups) { suite.groups.flat_map(&:groups).select { |group| tests_below(group).any? { |test| form_item?(test) } } }

  def tests_below(runnable)
    runnable.children.flat_map { |child| child < Inferno::Entities::Test ? [child] : tests_below(child) }
  end

  def form_item?(test)
    test.id.to_s.include?('_form_item_')
  end

  it 'splits each of the 15 groups with form item tests into two sub-groups, FHIR API then Form items, and nothing else' do
    expect(mixed_groups.size).to eq(15)
    mixed_groups.each do |group|
      expect(group.children.map(&:title)).to eq(['FHIR API', 'Form items']), group.id
      expect(group.children).to all(be < Inferno::Entities::TestGroup)
    end
  end

  it 'puts exactly the form item tests, 101 in all, in Form items, and every other test in FHIR API' do
    mixed_groups.each do |group|
      api, form_items = group.groups
      expect(api.tests).to all(satisfy { |test| !form_item?(test) }), group.id
      expect(form_items.tests).to all(satisfy { |test| form_item?(test) }), group.id
    end

    expect(mixed_groups.sum { |group| group.groups.last.tests.size }).to eq(101)
    response_api = mixed_groups.find { |group| group.id.end_with?('_questionnaire_response') }.groups.first
    expect(response_api.tests.map(&:id)).to include(end_with('_latest_completed_health_check_search_test'))
  end

  it 'gives the sub-groups of every group the same id suffixes and descriptions' do
    mixed_groups.each do |group|
      api, form_items = group.groups
      expect(api.id).to end_with('fhir_api')
      expect(form_items.id).to end_with('form_items')
      expect(api.description).to eq('Tests that send requests to the server and check the responses.')
      expect(form_items.description).to eq(
        'Tests that check whether the data fetched above can fill each health check form item. They send no requests, ' \
        'except the create and update items, which repeat the result of the test above.'
      )
    end
  end

  it 'explains in a group\'s description the kinds of form item test the group has, and nothing in a group without any' do
    weight = suite.groups.flat_map(&:groups).find { |group| group.id.end_with?('_shc_body_weight') }
    practitioner = suite.groups.flat_map(&:groups).find { |group| group.id.end_with?('_practitioner') }

    expect(weight.description).to include('## Form Items', 'the health check form', '**Can populate**', '**Can create**')
    expect(weight.description).not_to include('**Can show**', '**Can update**')
    expect(practitioner.description).not_to include('## Form Items')
  end

  it "keeps each group's tests, read top to bottom across its sub-groups, in its metadata.yml order" do
    mixed_groups.each do |group|
      listed = group.metadata.tests.map { |test| test[:id].to_s }
      expect(tests_below(group).map { |test| test.id.to_s.split('-').last }).to eq(listed), group.id
    end
  end

  it 'offers a run button on each group with sub-groups and none on the sub-groups' do
    mixed_groups.each do |group|
      expect(group).to be_run_as_group
      expect(group).to be_user_runnable
      expect(group.groups).to all(satisfy { |sub_group| !sub_group.user_runnable? })
    end
  end

  it 'lists all 101 form item tests in the Form Items Summary checklist, numbered inside their Form items sub-group' do
    checklist = SmartHealthChecksTestKit::FormItemsChecklist.new(suite, repo_create(:test_session, test_suite_id: suite.id).id).to_s

    expect(checklist).to start_with("**0 of 101** form items work with this server's data")
    expect(checklist).to include('| ⬜ | Name | 1.1.2.01 |')
  end

  it "fails when the generator's group template changes, which the kit's copy in group.rb.erb would not follow" do
    stock = File.join(Gem.loaded_specs['inferno_suite_generator'].full_gem_path, 'lib/inferno_suite_generator/templates/group.rb.erb')

    expect(Digest::SHA256.file(stock).hexdigest).to eq('019bf1311948bf8cd3722531ffe3a985d106033de1aca646be8ac0cce62fb203')
  end

  context 'when a group with sub-groups runs', :runnable do
    let(:suite_id) { 'smart_health_checks_v040_wip_forms' }
    let(:url) { 'https://fhir.example.com/r4' }

    it 'passes a Form items test on the resources the FHIR API search of the same run fetched' do
      weight = FHIR::Observation.new(id: 'weight-1', status: 'final', subject: { reference: 'Patient/pat-1' },
                                     code: { coding: [{ system: 'http://loinc.org', code: '29463-7' }, { system: 'http://snomed.info/sct', code: '27113001' }] },
                                     effectiveDateTime: (Date.today - 30).iso8601,
                                     valueQuantity: { value: 70, unit: 'kg', system: 'http://unitsofmeasure.org', code: 'kg' })
      bundle = FHIR::Bundle.new(type: 'searchset', entry: [{ fullUrl: "#{url}/Observation/weight-1", resource: weight }])
      stub_request(:any, /\A#{Regexp.escape(url)}/).to_return(status: 200, body: bundle.to_json,
                                                              headers: { 'Content-Type' => 'application/fhir+json' })
      group = mixed_groups.find { |mixed| mixed.id.end_with?('_shc_body_weight') }

      run(group, { url:, patient_ids: 'pat-1' })
      results = Inferno::Repositories::Results.new.current_results_for_test_session(test_session.id).to_h { |result| [result.test_id, result] }
      search = results[group.groups.first.tests.first.id]
      form_item = results[group.groups.last.tests.find { |test| test.id.end_with?('_weight_last_result_value_test') }.id]

      expect(search.result).to eq('pass'), search.result_message
      expect(form_item.result).to eq('pass'), form_item.result_message
    end
  end
end
