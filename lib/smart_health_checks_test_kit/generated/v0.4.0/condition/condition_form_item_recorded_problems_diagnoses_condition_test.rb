require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemRecordedProblemsDiagnosesConditionTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate code (CodeableConcept) in Recorded problems/diagnoses > Condition"
      description %(
Form item **Recorded problems/diagnoses > Condition**, in the Medical history and current problems section.
The form pre-fills it with this FHIRPath expression:

```
%ConditionRepeat.code.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\)
```
      )

      id :smart_health_checks_v040_condition_form_item_recorded_problems_diagnoses_condition_test

      def scratch_resources
        scratch[:condition_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ConditionRepeat.code.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first())",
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
