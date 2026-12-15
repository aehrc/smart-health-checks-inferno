require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class AllergyIntoleranceFormItemRecordedAdverseReactionRisksCommentTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate note.text (markdown) in Recorded adverse reaction risks > Comment"
      description %(
Form item **Recorded adverse reaction risks > Comment**, in the Allergies/adverse reactions section.
The form pre-fills it with this FHIRPath expression:

```
%AllergyIntoleranceRepeat.note[0].text
```
      )

      id :smart_health_checks_v040_allergy_intolerance_form_item_recorded_adverse_reaction_risks_comment_test

      def scratch_resources
        scratch[:allergy_intolerance_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%AllergyIntoleranceRepeat.note[0].text",
          source: "AllergyIntolerance",
          query: "AllergyIntolerance?patient={{%patient.id}}",
          variables: [
            { name: "AllergyIntoleranceRepeat", expression: "%AllergyIntolerance.entry.resource.where(clinicalStatus.coding.exists(code='active')).where(verificationStatus.coding.all(code.empty() or code='confirmed'))" }
          ]
        )
      end
    end
  end
end
