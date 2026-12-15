require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHomeAddressNoFixedAddressTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate noFixedAddress (boolean) in Home address > No fixed address"
      description %(
Form item **Home address > No fixed address**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%HomeAddressRepeat.extension\('http://hl7.org.au/fhir/StructureDefinition/no-fixed-address'\).value
```
      )

      id :smart_health_checks_v040_patient_form_item_home_address_no_fixed_address_test
      optional

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%HomeAddressRepeat.extension('http://hl7.org.au/fhir/StructureDefinition/no-fixed-address').value",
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
