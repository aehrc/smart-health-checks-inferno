require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class AllergyIntoleranceFormItemRecordedAdverseReactionRisksSubstanceTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate code (CodeableConcept) in Recorded adverse reaction risks > Substance"
      description %(
Form item **Recorded adverse reaction risks > Substance**, in the Allergies/adverse reactions section.
The form pre-fills it with this FHIRPath expression:

```
%AllergyIntoleranceRepeat.code.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\)
```
      )

      id :smart_health_checks_v040_allergy_intolerance_form_item_recorded_adverse_reaction_risks_substance_test

      def scratch_resources
        scratch[:allergy_intolerance_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%AllergyIntoleranceRepeat.code.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first())",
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
