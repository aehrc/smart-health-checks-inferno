require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemAgeTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate birthDate (date) in Age"
      description %(
Form item **Age**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
iif\(today\(\).toString\(\).select\(substring\(5,2\) & substring\(8,2\)\).toInteger\(\) > %patient.birthDate.toString\(\).select\(substring\(5,2\) & substring\(8,2\)\).toInteger\(\), today\(\).toString\(\).substring\(0,4\).toInteger\(\) - %patient.birthDate.toString\(\).substring\(0,4\).toInteger\(\), today\(\).toString\(\).substring\(0,4\).toInteger\(\) - %patient.birthDate.toString\(\).substring\(0,4\).toInteger\(\) - 1\)
```
      )

      id :smart_health_checks_v040_patient_form_item_age_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "iif(today().toString().select(substring(5,2) & substring(8,2)).toInteger() > %patient.birthDate.toString().select(substring(5,2) & substring(8,2)).toInteger(), today().toString().substring(0,4).toInteger() - %patient.birthDate.toString().substring(0,4).toInteger(), today().toString().substring(0,4).toInteger() - %patient.birthDate.toString().substring(0,4).toInteger() - 1)",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
