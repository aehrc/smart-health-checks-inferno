require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemPreferredNameTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate name (HumanName) in Preferred name"
      description %(
Form item **Preferred name**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
\(%patient.name.where\(use='usual'\).select\(\(family | \(given | prefix\).join\(' '\)\).join\(', '\).where\($this != ''\) | text\)\).first\(\)
```
      )

      id :smart_health_checks_v040_patient_form_item_preferred_name_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "(%patient.name.where(use='usual').select((family | (given | prefix).join(' ')).join(', ').where($this != '') | text)).first()",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
