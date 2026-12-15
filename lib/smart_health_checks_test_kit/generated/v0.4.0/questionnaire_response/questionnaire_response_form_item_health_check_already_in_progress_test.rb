require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class QuestionnaireResponseFormItemHealthCheckAlreadyInProgressTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate status (code) in Health check already in progress?"
      description %(
Form item **Health check already in progress?**, in the About the health check section.
The form pre-fills it with this FHIRPath expression:

```
%QuestionnaireResponseLatest.entry.resource.where\(status='in-progress'\).exists\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_questionnaire_response_form_item_health_check_already_in_progress_test

      def scratch_resources
        scratch[:questionnaire_response_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%QuestionnaireResponseLatest.entry.resource.where(status='in-progress').exists()",
          source: "QuestionnaireResponseLatest",
          query: "QuestionnaireResponse?questionnaire=http://www.health.gov.au/assessments/mbs/715&_count=1&_sort=-authored&patient={{%patient.id}}",
          variables: []
        )
      end
    end
  end
end
