require_relative '../../../questionnaire_tests/repeat_result_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class AllergyIntoleranceFormItemRecordedAdverseReactionRisksTest < Inferno::Test
      include SmartHealthChecksTestKit::RepeatResultTest

      title "Can update AllergyIntolerance from Recorded adverse reaction risks"
      description %(
Form item **Recorded adverse reaction risks**, in the Allergies/adverse reactions section.
The form updates the recorded AllergyIntolerance from its answers with a FHIRPath Patch.

This test repeats the result of this group's FHIRPath Patch test. The patch that test sends is a sample from the test kit's data or the Extra Transaction Bundle input, not the form's own output.
      )

      id :smart_health_checks_v040_allergy_intolerance_form_item_recorded_adverse_reaction_risks_test

      run do
        repeat_result_of :smart_health_checks_v040_allergy_intolerance_fhirpath_json_patch_test
      end
    end
  end
end
