require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemMedicareNumberExpiryTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate identifier.period.end (dateTime) in Medicare number > Expiry"
      description %(
Form item **Medicare number > Expiry**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%MedicareNumberRepeat.period.end.toString\(\)
```
      )

      id :smart_health_checks_v040_patient_form_item_medicare_number_expiry_test
      optional

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%MedicareNumberRepeat.period.end.toString()",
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
