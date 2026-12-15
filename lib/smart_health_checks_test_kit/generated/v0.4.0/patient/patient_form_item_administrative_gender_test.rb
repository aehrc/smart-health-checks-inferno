require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemAdministrativeGenderTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate gender (code) in Administrative gender"
      description %(
Form item **Administrative gender**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.gender
```
      )

      id :smart_health_checks_v040_patient_form_item_administrative_gender_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.gender",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
