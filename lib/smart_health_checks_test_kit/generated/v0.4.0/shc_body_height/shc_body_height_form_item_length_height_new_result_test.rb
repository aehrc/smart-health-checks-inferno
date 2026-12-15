require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyHeightFormItemLengthHeightNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Body Height from Length/Height > New result"
      description %(
Form item **Length/Height > New result**, in the Examination section.
The form creates a Body Height from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_body_height_form_item_length_height_new_result_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_body_height_create_test
      end
    end
  end
end
