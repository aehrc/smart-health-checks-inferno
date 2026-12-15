require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHomeAddressStreetAddressTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.line (string) in Home address > Street address"
      description %(
Form item **Home address > Street address**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%HomeAddressRepeat.select\(line.join\(', '\)\)
```
      )

      id :smart_health_checks_v040_patient_form_item_home_address_street_address_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%HomeAddressRepeat.select(line.join(', '))",
          source: "patient",
          type: "Patient",
          variables: [
            { name: "HomeAddressRepeat", expression: "%patient.address.where(all(use='home' and (type.empty() or type!='postal')))" }
          ]
        )
      end
    end
  end
end
