require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHomeAddressStateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate address.state (string) in Home address > State"
      description %(
Form item **Home address > State**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%HomeAddressRepeat.state
```
      )

      id :smart_health_checks_v040_patient_form_item_home_address_state_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%HomeAddressRepeat.state",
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
