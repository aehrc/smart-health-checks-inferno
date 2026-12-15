require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcSmokingStatusFormItemNewStatusTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Smoking Status from New status"
      description %(
Form item **New status**, in the Substance use, including tobacco section.
The form creates a Smoking Status from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_smoking_status_form_item_new_status_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_smoking_status_create_test
      end
    end
  end
end
