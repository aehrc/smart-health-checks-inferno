require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemMedicareNumberReferenceNumberTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate identifier.value (string) in Medicare number > Reference number"
      description %(
Form item **Medicare number > Reference number**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%MedicareNumberRepeat.value.substring\(10,1\)
```
      )

      id :smart_health_checks_v040_patient_form_item_medicare_number_reference_number_test
      optional

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%MedicareNumberRepeat.value.substring(10,1)",
          source: "patient",
          type: "Patient",
          variables: [
            { name: "MedicareNumberRepeat", expression: "%patient.identifier.where(type.coding.exists(system='http://terminology.hl7.org/CodeSystem/v2-0203' and code='MC'))" }
          ]
        )
      end
    end
  end
end
