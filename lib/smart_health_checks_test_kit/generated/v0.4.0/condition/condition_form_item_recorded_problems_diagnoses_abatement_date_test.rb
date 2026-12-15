require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemRecordedProblemsDiagnosesAbatementDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate abatement (dateTime) in Recorded problems/diagnoses > Abatement date"
      description %(
Form item **Recorded problems/diagnoses > Abatement date**, in the Medical history and current problems section.
The form pre-fills it with this FHIRPath expression:

```
%ConditionRepeat.abatement.ofType\(dateTime\).toString\(\).substring\(0,10\).toDate\(\)
```
      )

      id :smart_health_checks_v040_condition_form_item_recorded_problems_diagnoses_abatement_date_test

      def scratch_resources
        scratch[:condition_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ConditionRepeat.abatement.ofType(dateTime).toString().substring(0,10).toDate()",
          source: "Condition",
          query: "Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item",
          variables: [
            { name: "ConditionRepeat", expression: "%Condition.entry.resource.where(verificationStatus.coding.all(code.empty() or code='confirmed'))" }
          ]
        )
      end
    end
  end
end
