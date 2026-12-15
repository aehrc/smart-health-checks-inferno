require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemSexAssignedAtBirthTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate recordedSexOrGender (CodeableConcept) in Sex assigned at birth"
      description %(
Form item **Sex assigned at birth**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%SexAtBirthCoding
```

Only element presence is checked, on the Patient: the test does not apply the form's filters on the extension's type and end date.
      )

      id :smart_health_checks_v040_patient_form_item_sex_assigned_at_birth_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_presence_test(
          elements: [
            "extension('http://hl7.org/fhir/StructureDefinition/individual-recordedSexOrGender')"
          ],
          type: "Patient"
        )
      end
    end
  end
end
