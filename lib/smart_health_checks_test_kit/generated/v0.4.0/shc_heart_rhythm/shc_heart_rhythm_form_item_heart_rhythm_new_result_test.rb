require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeartRhythmFormItemHeartRhythmNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Heart Rhythm from Heart rhythm > New result"
      description %(
Form item **Heart rhythm > New result**, in the Examination section.
The form creates a Heart Rhythm from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_shc_heart_rhythm_form_item_heart_rhythm_new_result_test

      run do
        repeat_result_of :smart_health_checks_v040_shc_heart_rhythm_create_test
      end
    end
  end
end
