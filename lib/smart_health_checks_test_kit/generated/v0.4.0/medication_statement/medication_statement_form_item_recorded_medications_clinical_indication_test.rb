require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class MedicationStatementFormItemRecordedMedicationsClinicalIndicationTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate reasonCode (CodeableConcept) in Recorded medications > Clinical indication"
      description %(
Form item **Recorded medications > Clinical indication**, in the Regular medications section.
The form pre-fills it with this FHIRPath expression:

```
%MedicationStatementRepeat.reasonCode.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\)
```
      )

      id :smart_health_checks_v040_medication_statement_form_item_recorded_medications_clinical_indication_test

      def scratch_resources
        scratch[:medication_statement_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%MedicationStatementRepeat.reasonCode.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first())",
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
