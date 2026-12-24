# frozen_string_literal: true

require_relative 'item_call'
require_relative 'questionnaire_ids'
require_relative 'test_file'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The test that searches for a listed form's completed responses.
    class CompletedSearch
      def initialize(form)
        @id, @url, @title = form.root.values_at('id', 'url', 'title')
      end

      def content
        TestFile::Content.new(
          name: "Latest completed #{health_check? ? 'health check' : @id.underscore} search",
          title: "Server returns completed #{response}s for QuestionnaireResponse search by patient + questionnaire + status",
          description: <<~DESCRIPTION.strip,
            Searches QuestionnaireResponse by `patient`, `questionnaire=#{@url}` and `status=completed` for each patient#{purpose}. The QuestionnaireResponse item tests after this one also read the results.

            This test is optional, because the IG's CapabilityStatement does not list this combination of search parameters. It skips when the server returns no completed #{response}.
          DESCRIPTION
          call: ItemCall::Call.new(module_name: 'SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest',
                                   require_path: 'questionnaire_tests/latest_completed_health_check_search_test',
                                   method: :perform_latest_completed_health_check_search,
                                   argument: { questionnaire: @url }, inputs: [:patient_ids])
        )
      end

      private

      def health_check? = @id == HEALTH_CHECK_ID

      def response
        health_check? ? 'health check' : "#{@title} response"
      end

      def purpose
        ', as the health check form does to find the date of the last completed health check' if health_check?
      end
    end
  end
end
