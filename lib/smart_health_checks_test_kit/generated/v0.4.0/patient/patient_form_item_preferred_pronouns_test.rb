require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPreferredPronounsTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate individualPronouns (CodeableConcept) in Preferred pronouns"
      description %(
Form item **Preferred pronouns**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.extension.where\(exists\(url='http://hl7.org/fhir/StructureDefinition/individual-pronouns'\) and extension.where\(url='period'\).value.end.empty\(\)\).extension.where\(url='value'\).value.coding
```
      )

      id :smart_health_checks_v040_patient_form_item_preferred_pronouns_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.extension.where(exists(url='http://hl7.org/fhir/StructureDefinition/individual-pronouns') and extension.where(url='period').value.end.empty()).extension.where(url='value').value.coding",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
