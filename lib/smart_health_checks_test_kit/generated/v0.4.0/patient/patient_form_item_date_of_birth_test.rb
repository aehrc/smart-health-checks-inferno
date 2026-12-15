require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemDateOfBirthTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate birthDate (date) in Date of birth"
      description %(
Form item **Date of birth**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.birthDate
```
      )

      id :smart_health_checks_v040_patient_form_item_date_of_birth_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.birthDate",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
