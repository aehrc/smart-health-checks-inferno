require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class AllergyIntoleranceFormItemNewAdverseReactionRisksTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can create AllergyIntolerance from New adverse reaction risks"
      description %(
Form item **New adverse reaction risks**, in the Allergies/adverse reactions section.
The form creates an AllergyIntolerance from its answers.

This test repeats the result of this group's create test. The resource that test sends is a sample from the test kit's data, not the form's own output.
      )

      id :smart_health_checks_v040_allergy_intolerance_form_item_new_adverse_reaction_risks_test

      run do
        repeat_result_of :smart_health_checks_v040_allergy_intolerance_create_test
      end
    end
  end
end
