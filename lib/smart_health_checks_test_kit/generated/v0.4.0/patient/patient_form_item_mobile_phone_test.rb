require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemMobilePhoneTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate telecom (ContactPoint) in Mobile phone"
      description %(
Form item **Mobile phone**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.telecom.where\(system = 'phone' and use = 'mobile'\).value
```
      )

      id :smart_health_checks_v040_patient_form_item_mobile_phone_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.telecom.where(system = 'phone' and use = 'mobile').value",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
