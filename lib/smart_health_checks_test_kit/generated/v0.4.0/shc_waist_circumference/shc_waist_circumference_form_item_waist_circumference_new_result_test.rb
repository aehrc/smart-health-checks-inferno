require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcWaistCircumferenceFormItemWaistCircumferenceNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Waist Circumference from Waist circumference > New result"
      description %(
Form item **Waist circumference > New result**, in the Examination section.
The form creates a Waist Circumference from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_waist_circumference_form_item_waist_circumference_new_result_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_waist_circumference_create_test
      end
    end
  end
end
