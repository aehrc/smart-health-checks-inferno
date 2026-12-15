require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHomeAddressCityTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.city (string) in Home address > City"
      description %(
Form item **Home address > City**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%HomeAddressRepeat.city
```
      )

      id :smart_health_checks_v040_patient_form_item_home_address_city_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%HomeAddressRepeat.city",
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
