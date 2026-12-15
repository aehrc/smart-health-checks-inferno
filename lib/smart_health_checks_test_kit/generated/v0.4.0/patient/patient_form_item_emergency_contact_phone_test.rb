require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemEmergencyContactPhoneTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate contact.telecom (ContactPoint) in Emergency contact > Phone"
      description %(
Form item **Emergency contact > Phone**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%EmergencyContactRepeat.telecom.value
```
      )

      id :smart_health_checks_v040_patient_form_item_emergency_contact_phone_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%EmergencyContactRepeat.telecom.value",
          source: "patient",
          type: "Patient",
          variables: [
            { name: "EmergencyContactRepeat", expression: "%patient.contact.where(relationship.coding.exists(code = 'C'))" }
          ]
        )
      end
    end
  end
end
