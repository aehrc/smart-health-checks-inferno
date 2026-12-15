require_relative '../../../questionnaire_tests/latest_completed_health_check_search_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class QuestionnaireResponseLatestCompletedHealthCheckSearchTest < Inferno::Test
      include SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest

      title "Server returns completed health checks for QuestionnaireResponse search by patient + questionnaire + status"
      description %(
Searches QuestionnaireResponse by `patient`, `questionnaire=http://www.health.gov.au/assessments/mbs/715` and `status=completed` for each patient, as the health check form does to find the date of the last completed health check. The QuestionnaireResponse item tests after this one also read the results.

This test is optional, because the IG's CapabilityStatement does not list this combination of search parameters. It skips when the server returns no completed health check.
      )

      id :smart_health_checks_v040_questionnaire_response_latest_completed_health_check_search_test
      input :patient_ids

      def scratch_resources
        scratch[:questionnaire_response_resources] ||= {}
      end

      run do
        perform_latest_completed_health_check_search
      end
    end
  end
end
