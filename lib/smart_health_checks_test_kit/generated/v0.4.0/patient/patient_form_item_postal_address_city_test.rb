require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPostalAddressCityTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.city (string) in Postal address > City"
      description %(
Form item **Postal address > City**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%PostalAddressRepeat.city
```
      )

      id :smart_health_checks_v040_patient_form_item_postal_address_city_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%PostalAddressRepeat.city",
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
