require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemAboriginalAndOrTorresStraitIslanderStatusTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate indigenousStatus (Coding) in Aboriginal and/or Torres Strait Islander status"
      description %(
Form item **Aboriginal and/or Torres Strait Islander status**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.extension.where\(url='http://hl7.org.au/fhir/StructureDefinition/indigenous-status'\).value
```
      )

      id :smart_health_checks_v040_patient_form_item_aboriginal_and_or_torres_strait_islander_status_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.extension.where(url='http://hl7.org.au/fhir/StructureDefinition/indigenous-status').value",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
