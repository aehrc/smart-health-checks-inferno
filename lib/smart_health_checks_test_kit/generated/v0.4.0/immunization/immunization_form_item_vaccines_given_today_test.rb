require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ImmunizationFormItemVaccinesGivenTodayTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create Immunization from Vaccines given today"
      description %(
Form item **Vaccines given today**, in the Immunisation section.
The form creates an Immunization from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_immunization_form_item_vaccines_given_today_test

      run do
        repeat_result_of :smart_health_checks_v040_immunization_create_test
      end
    end
  end
end
