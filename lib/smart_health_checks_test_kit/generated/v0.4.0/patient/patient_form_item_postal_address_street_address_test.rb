require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPostalAddressStreetAddressTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.line (string) in Postal address > Street address"
      description %(
Form item **Postal address > Street address**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%PostalAddressRepeat.select\(line.join\(', '\)\)
```
      )

      id :smart_health_checks_v040_patient_form_item_postal_address_street_address_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%PostalAddressRepeat.select(line.join(', '))",
          source: "patient",
          type: "Patient",
          variables: [
            { name: "PostalAddressRepeat", expression: "%patient.address.where(type='postal')" }
          ]
        )
      end
    end
  end
end
