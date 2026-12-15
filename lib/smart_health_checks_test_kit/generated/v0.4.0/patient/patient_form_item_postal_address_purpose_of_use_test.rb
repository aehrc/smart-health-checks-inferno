require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPostalAddressPurposeOfUseTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.use (code) in Postal address > Purpose of use"
      description %(
Form item **Postal address > Purpose of use**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%PostalAddressRepeat.use
```
      )

      id :smart_health_checks_v040_patient_form_item_postal_address_purpose_of_use_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%PostalAddressRepeat.use",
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
