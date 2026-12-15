require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemRecordedProblemsDiagnosesTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can update Condition from Recorded problems/diagnoses"
      description %(
Form item **Recorded problems/diagnoses**, in the Medical history and current problems section.
The form updates the recorded Condition from its answers with a FHIRPath Patch.

This test repeats the result of this group's FHIRPath Patch test. The patch that test sends is a sample from the test kit's data or the Extra Transaction Bundle input, not the form's own output.
      )

      id :smart_health_checks_v040_condition_form_item_recorded_problems_diagnoses_test

      run do
        repeat_result_of :smart_health_checks_v040_condition_fhirpath_json_patch_test
      end
    end
  end
end
