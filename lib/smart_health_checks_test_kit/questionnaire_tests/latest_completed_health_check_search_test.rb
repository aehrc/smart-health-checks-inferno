# frozen_string_literal: true

module SmartHealthChecksTestKit
  # Searches QuestionnaireResponse for a form's completed responses.
  # The including test defines `scratch_resources`; results go to its `:all` list, where the populate tests read them.
  module LatestCompletedHealthCheckSearchTest
    # The IG's CapabilityStatement does not list patient + questionnaire + status, so servers may reject it.
    def self.included(test)
      test.optional
    end

    # `questionnaire` is the form's canonical URL.
    def perform_latest_completed_health_check_search(questionnaire:)
      patient_id_list = patient_ids.split(',').map(&:strip)
      returned = patient_id_list.flat_map { |patient_id| search_for(patient_id, questionnaire) }
      skip_if returned.empty?,
              "No completed QuestionnaireResponse resources for #{questionnaire} were returned for patients #{patient_id_list.join(', ')}."

      (scratch_resources[:all] ||= []).concat(returned).uniq!
    end

    private

    def search_for(patient_id, questionnaire)
      fhir_search('QuestionnaireResponse', params: { patient: patient_id, questionnaire:, status: 'completed' })
      assert_response_status(200)
      assert_resource_type(:bundle)
      resource.entry.map(&:resource).select { |found| found&.resourceType == 'QuestionnaireResponse' }
    end
  end
end
