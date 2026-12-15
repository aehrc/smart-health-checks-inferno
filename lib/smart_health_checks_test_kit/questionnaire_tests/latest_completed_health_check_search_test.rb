# frozen_string_literal: true

module SmartHealthChecksTestKit
  # Searches QuestionnaireResponse the way the health check form finds the date of the last completed health check.
  # The including test defines `scratch_resources`; results go to its `:all` list, where the populate tests read them.
  module LatestCompletedHealthCheckSearchTest
    HEALTH_CHECK_QUESTIONNAIRE = 'http://www.health.gov.au/assessments/mbs/715'

    # The IG's CapabilityStatement does not list patient + questionnaire + status, so servers may reject it.
    def self.included(test)
      test.optional
    end

    def perform_latest_completed_health_check_search
      patient_ids.split(',').map(&:strip).each do |patient_id|
        (scratch_resources[:all] ||= []).concat(search_for(patient_id)).uniq!
      end
    end

    private

    def search_for(patient_id)
      fhir_search('QuestionnaireResponse',
                  params: { patient: patient_id, questionnaire: HEALTH_CHECK_QUESTIONNAIRE, status: 'completed' })
      assert_response_status(200)
      assert_resource_type(:bundle)
      resource.entry.map(&:resource)
    end
  end
end
