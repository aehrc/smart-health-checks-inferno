require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBloodPressureFormItemBloodPressureNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Blood Pressure from Blood pressure > New result"
      description %(
Form item **Blood pressure > New result**, in the Examination section.
The form creates a Blood Pressure from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_blood_pressure_form_item_blood_pressure_new_result_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_blood_pressure_create_test
      end
    end
  end
end
