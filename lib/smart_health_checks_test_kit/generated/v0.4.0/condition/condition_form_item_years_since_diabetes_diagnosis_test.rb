require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemYearsSinceDiabetesDiagnosisTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate onset (dateTime) and code (CodeableConcept) in Years since diabetes diagnosis"
      description %(
Form item **Years since diabetes diagnosis**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%diabetesYearsFinal
```

Only element presence is checked, on a fetched problem: the test checks neither the diagnosis code nor the form's filter on active and confirmed status.
      )

      id :smart_health_checks_v040_condition_form_item_years_since_diabetes_diagnosis_test

      def scratch_resources
        scratch[:condition_resources] ||= {}
      end

      run do
        perform_presence_test(
          elements: [
            "onset.ofType(dateTime)",
            "code"
          ],
          query: "Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item"
        )
      end
    end
  end
end
