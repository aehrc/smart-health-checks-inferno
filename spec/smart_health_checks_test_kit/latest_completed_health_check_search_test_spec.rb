# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/latest_completed_health_check_search_test'

module LatestCompletedHealthCheckSearchSpec
  class Suite < Inferno::TestSuite
    id :latest_completed_health_check_search_spec_suite

    input :url
    fhir_client { url :url }

    group do
      id :questionnaire_response
      run_as_group
      input :patient_ids

      test(id: :required_search) do
        run { pass }
      end

      test(id: :latest_completed_search) do
        include SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest

        def scratch_resources
          scratch[:questionnaire_response_resources] ||= {}
        end

        run { perform_latest_completed_health_check_search(questionnaire: 'http://www.health.gov.au/assessments/mbs/715') }
      end

      test(id: :stub_populate_test) do
        output :saved_ids

        run do
          saved = scratch.dig(:questionnaire_response_resources, :all) || []
          output saved_ids: saved.map(&:id).sort.join(',')
        end
      end
    end

    group do
      id :other_form
      input :patient_ids

      test(id: :latest_completed_search) do
        include SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest

        run { perform_latest_completed_health_check_search(questionnaire: 'https://example.org/fhir/Questionnaire/other-form') }
      end
    end
  end

  Suite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest do
  let(:url) { 'http://example.org/fhir' }
  let(:test_session) { repo_create(:test_session, test_suite_id: 'latest_completed_health_check_search_spec_suite') }
  let(:session_data_repo) { Inferno::Repositories::SessionData.new }
  let(:results_repo) { Inferno::Repositories::Results.new }
  let(:group) { Inferno::Repositories::TestGroups.new.find('latest_completed_health_check_search_spec_suite-questionnaire_response') }
  let(:search_test) { group.tests.find { |test| test.id.end_with?('latest_completed_search') } }

  def bundle_of(*resources)
    FHIR::Bundle.new(type: 'searchset', entry: resources.map { |resource| { resource: } })
  end

  def run_group(patient_ids)
    { url:, patient_ids: }.each do |name, value|
      session_data_repo.save(test_session_id: test_session.id, name:, value:, type: 'text')
    end
    test_run = Inferno::Repositories::TestRuns.new.create(test_session_id: test_session.id, test_group_id: group.id)
    Inferno::TestRunner.new(test_session:, test_run:).run(group)
  end

  def saved_ids
    session_data_repo.load(test_session_id: test_session.id, name: 'saved_ids').to_s
  end

  def result_of(runnable)
    results_repo.current_result_for_test_session(test_session.id, **runnable.reference_hash)
  end

  it 'searches by patient, the health check questionnaire and status=completed, without _count or _sort' do
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body: bundle_of.to_json)

    run_group('patient-a')

    expect(
      a_request(:get, "#{url}/QuestionnaireResponse").with(
        query: { 'patient' => 'patient-a', 'questionnaire' => 'http://www.health.gov.au/assessments/mbs/715', 'status' => 'completed' }
      )
    ).to have_been_made.once
    expect(a_request(:any, /.*/)).to have_been_made.once
  end

  context 'with a form other than the health check' do
    let(:group) { Inferno::Repositories::TestGroups.new.find('latest_completed_health_check_search_spec_suite-other_form') }

    it "searches by that form's canonical URL, and does not call it a health check when nothing is returned" do
      stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body: bundle_of.to_json)

      run_group('patient-a')

      expect(
        a_request(:get, "#{url}/QuestionnaireResponse").with(
          query: { 'patient' => 'patient-a', 'questionnaire' => 'https://example.org/fhir/Questionnaire/other-form', 'status' => 'completed' }
        )
      ).to have_been_made.once
      expect(a_request(:any, /.*/)).to have_been_made.once
      expect(result_of(search_test)).to have_attributes(
        result: 'skip',
        result_message: 'No completed QuestionnaireResponse resources for https://example.org/fhir/Questionnaire/other-form ' \
                        'were returned for patients patient-a.'
      )
    end
  end

  it 'is optional, because the CapabilityStatement does not list this combination of parameters' do
    expect(search_test).to be_optional
  end

  it 'fails on a 400 from the server, and the group still passes on its required tests' do
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse})
      .to_return(status: 400, body: FHIR::OperationOutcome.new(issue: [{ severity: 'error', code: 'not-supported' }]).to_json)

    run_group('patient-a')

    expect(result_of(search_test).result).to eq('fail')
    expect(result_of(group).result).to eq('pass')
  end

  it 'skips with a message when no patient has a completed health check' do
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body: bundle_of.to_json)

    run_group('patient-a, patient-b')

    expect(result_of(search_test)).to have_attributes(
      result: 'skip', result_message: a_string_including('No completed QuestionnaireResponse resources for http://www.health.gov.au/assessments/mbs/715')
    )
  end

  it 'skips and saves nothing when the server returns only an OperationOutcome' do
    outcome = FHIR::OperationOutcome.new(id: 'outcome', issue: [{ severity: 'warning', code: 'not-supported' }])
    body = FHIR::Bundle.new(type: 'searchset', entry: [{ resource: outcome, search: { mode: 'outcome' } }]).to_json
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body:)

    run_group('patient-a')

    expect(result_of(search_test).result).to eq('skip')
    expect(saved_ids).to eq('')
  end

  it 'saves only the QuestionnaireResponse when the Bundle also holds an OperationOutcome' do
    outcome = FHIR::OperationOutcome.new(id: 'outcome', issue: [{ severity: 'information', code: 'informational' }])
    response = FHIR::QuestionnaireResponse.new(id: 'qr-a', status: 'completed')
    body = FHIR::Bundle.new(
      type: 'searchset',
      entry: [{ resource: response, search: { mode: 'match' } }, { resource: outcome, search: { mode: 'outcome' } }]
    ).to_json
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body:)

    run_group('patient-a')

    expect(result_of(search_test).result).to eq('pass')
    expect(saved_ids).to eq('qr-a')
  end

  it 'ignores a Bundle entry that has no resource' do
    response = FHIR::QuestionnaireResponse.new(id: 'qr-a', status: 'completed')
    body = FHIR::Bundle.new(
      type: 'searchset', entry: [{ fullUrl: "#{url}/QuestionnaireResponse/gone" }, { resource: response }]
    ).to_json
    stub_request(:get, %r{\A#{url}/QuestionnaireResponse}).to_return(status: 200, body:)

    run_group('patient-a')

    expect(result_of(search_test).result).to eq('pass')
    expect(saved_ids).to eq('qr-a')
  end

  it "saves every patient's results for the group's later tests" do
    { 'patient-a' => 'qr-a', 'patient-b' => 'qr-b' }.each do |patient_id, response_id|
      body = bundle_of(FHIR::QuestionnaireResponse.new(id: response_id, status: 'completed')).to_json
      stub_request(:get, "#{url}/QuestionnaireResponse")
        .with(query: hash_including('patient' => patient_id))
        .to_return(status: 200, body:)
    end

    run_group('patient-a, patient-b')

    expect(result_of(search_test).result).to eq('pass')
    expect(saved_ids).to eq('qr-a,qr-b')
  end
end
