# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/latest_completed_health_check_search_test'

module LatestCompletedHealthCheckSearchSpec
  class Suite < Inferno::TestSuite
    id :latest_completed_health_check_search_spec_suite
    input :url
    fhir_client { url :url }

    group do
      id :questionnaire_response
      input :patient_ids

      test do
        include SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest

        id :search
        run { perform_latest_completed_health_check_search(questionnaire: 'http://www.health.gov.au/assessments/mbs/715') }

        def scratch_resources
          scratch[:questionnaire_response_resources] ||= {}
        end
      end
    end
  end

  Suite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest, :runnable do
  let(:suite_id) { 'latest_completed_health_check_search_spec_suite' }
  let(:url) { 'http://example.org/fhir' }
  let(:search_test) { find_test(suite, 'search') }
  let(:scratch) { {} }

  def stub_search(patient, *resources, status: 200)
    body = FHIR::Bundle.new(type: 'searchset', entry: resources.map { |resource| { resource: } }).to_json
    query = { patient:, questionnaire: 'http://www.health.gov.au/assessments/mbs/715', status: 'completed' }
    stub_request(:get, "#{url}/QuestionnaireResponse").with(query:).to_return(status:, body:)
  end

  def response(id)
    FHIR::QuestionnaireResponse.new(id:, status: 'completed')
  end

  def search(patient_ids)
    run(search_test, { url:, patient_ids: }, scratch).result
  end

  it "passes on completed responses and saves every patient's for the later tests" do
    stub_search('patient-a', response('qr-a'), FHIR::OperationOutcome.new)
    stub_search('patient-b', response('qr-b'))

    expect(search('patient-a, patient-b')).to eq('pass')
    expect(scratch.dig(:questionnaire_response_resources, :all).map(&:id)).to eq(%w[qr-a qr-b])
  end

  it 'fails on an error status' do
    stub_search('patient-a', status: 400)

    expect(search('patient-a')).to eq('fail')
  end

  it 'skips when no patient has a completed response' do
    stub_search('patient-a')

    expect(search('patient-a')).to eq('skip')
  end

  it 'is optional, because servers may not support this combination of parameters' do
    expect(search_test).to be_optional
  end
end
