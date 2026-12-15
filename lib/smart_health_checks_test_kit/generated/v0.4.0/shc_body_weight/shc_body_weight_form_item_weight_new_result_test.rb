require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyWeightFormItemWeightNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Body Weight from Weight > New result"
      description %(
Form item **Weight > New result**, in the Examination section.
The form creates a Body Weight from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_body_weight_form_item_weight_new_result_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_body_weight_create_test
      end
    end
  end
end
