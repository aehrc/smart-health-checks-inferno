require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemEmergencyContactNameTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate contact.name (HumanName) in Emergency contact > Name"
      description %(
Form item **Emergency contact > Name**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%EmergencyContactRepeat.name.select\(\(family | \(given | prefix\).join\(' '\)\).join\(', '\).where\($this != ''\) | text\)
```
      )

      id :smart_health_checks_v040_patient_form_item_emergency_contact_name_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%EmergencyContactRepeat.name.select((family | (given | prefix).join(' ')).join(', ').where($this != '') | text)",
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
