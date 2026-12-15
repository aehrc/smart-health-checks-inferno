require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class QuestionnaireResponseFormItemDateOfLastCompletedHealthCheckTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate authored (dateTime) in Date of last completed health check"
      description %(
Form item **Date of last completed health check**, in the About the health check section.
The form pre-fills it with this FHIRPath expression:

```
%QuestionnaireResponseLatestCompleted.entry.resource.authored.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_questionnaire_response_form_item_date_of_last_completed_health_check_test

      def scratch_resources
        scratch[:questionnaire_response_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%QuestionnaireResponseLatestCompleted.entry.resource.authored.toString().substring(0,10).toDate()",
          source: "QuestionnaireResponseLatestCompleted",
          query: "QuestionnaireResponse?questionnaire=http://www.health.gov.au/assessments/mbs/715&status=completed&_count=1&_sort=-authored&patient={{%patient.id}}",
          variables: []
        )
      end
    end
  end
end
