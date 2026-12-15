require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class MedicationStatementFormItemRecordedMedicationsDosageTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate dosage.text (string) in Recorded medications > Dosage"
      description %(
Form item **Recorded medications > Dosage**, in the Regular medications section.
The form pre-fills it with this FHIRPath expression:

```
%MedicationStatementRepeat.dosage.text
```
      )

      id :smart_health_checks_v040_medication_statement_form_item_recorded_medications_dosage_test

      def scratch_resources
        scratch[:medication_statement_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%MedicationStatementRepeat.dosage.text",
          source: "MedicationStatement",
          query: "MedicationStatement?patient={{%patient.id}}&status=active&_include=MedicationStatement:medication",
          variables: [
            { name: "MedicationStatementRepeat", expression: "%MedicationStatement.entry.resource.ofType(MedicationStatement)" }
          ]
        )
      end
    end
  end
end
