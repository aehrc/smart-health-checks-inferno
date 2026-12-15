require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPostalAddressPostcodeTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.postalCode (string) in Postal address > Postcode"
      description %(
Form item **Postal address > Postcode**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%PostalAddressRepeat.postalCode
```
      )

      id :smart_health_checks_v040_patient_form_item_postal_address_postcode_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%PostalAddressRepeat.postalCode",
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
