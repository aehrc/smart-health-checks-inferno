require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFormItemNewProblemsDiagnosesTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Condition from New problems/diagnoses"
      description %(
Form item **New problems/diagnoses**, in the Medical history and current problems section.
The form creates a Condition from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_condition_form_item_new_problems_diagnoses_test

      run do
        repeat_result_of :smart_health_checks_v040_condition_create_test
      end
    end
  end
end
