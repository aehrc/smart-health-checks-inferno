require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class MedicationStatementFormItemNewMedicationsTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create MedicationStatement from New medications"
      description %(
Form item **New medications**, in the Regular medications section.
The form creates a MedicationStatement from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_medication_statement_form_item_new_medications_test

      run do
        repeat_result_of :smart_health_checks_v040_medication_statement_create_test
      end
    end
  end
end
