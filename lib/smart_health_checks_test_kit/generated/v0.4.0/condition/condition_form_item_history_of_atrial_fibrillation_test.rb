require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemHistoryOfAtrialFibrillationTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate code (CodeableConcept) in History of atrial fibrillation"
      description %(
Form item **History of atrial fibrillation**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%conditionAtrialFibrillationExists or %newDiagnosisAtrialFibrillationExists or {}
```

Only element presence is checked, on a fetched problem: the test checks neither the diagnosis code nor the form's filter on active and confirmed status.
      )

      id :smart_health_checks_v040_condition_form_item_history_of_atrial_fibrillation_test

      def scratch_resources
        scratch[:condition_resources] ||= {}
      end

      run do
        perform_presence_test(
          elements: [
            "code"
          ],
          query: "Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item"
        )
      end
    end
  end
end
