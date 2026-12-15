require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHomeAddressPostcodeTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.postalCode (string) in Home address > Postcode"
      description %(
Form item **Home address > Postcode**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%HomeAddressRepeat.postalCode
```
      )

      id :smart_health_checks_v040_patient_form_item_home_address_postcode_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%HomeAddressRepeat.postalCode",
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
