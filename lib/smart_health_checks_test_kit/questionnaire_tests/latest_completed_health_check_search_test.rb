# frozen_string_literal: true

module SmartHealthChecksTestKit
  # Searches QuestionnaireResponse the way the health check form finds the date of the last completed health check.
  module LatestCompletedHealthCheckSearchTest
    HEALTH_CHECK_QUESTIONNAIRE = 'http://www.health.gov.au/assessments/mbs/715'

    def perform_latest_completed_health_check_search
      patient_ids.split(',').map(&:strip).each do |patient_id|
        fhir_search('QuestionnaireResponse',
                    params: { patient: patient_id, questionnaire: HEALTH_CHECK_QUESTIONNAIRE, status: 'completed' })
      end
    end
  end
end
