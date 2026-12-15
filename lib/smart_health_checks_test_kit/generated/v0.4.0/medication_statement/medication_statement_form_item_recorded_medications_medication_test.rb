require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class MedicationStatementFormItemRecordedMedicationsMedicationTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate medication (CodeableConcept or Reference) in Recorded medications > Medication"
      description %(
Form item **Recorded medications > Medication**, in the Regular medications section.
The form pre-fills it with this FHIRPath expression:

```
iif\(%MedicationStatementRepeat.medication.reference.replace\('#', ''\) in %medicationsFromContained.id, %medicationsFromContained.where\(id = %MedicationStatementRepeat.medication.reference.replace\('#', ''\)\).code.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\), iif\(%MedicationStatementRepeat.medication.reference.replace\('Medication/', ''\) in %medicationsFromRef.id , %medicationsFromRef.where\(id = %MedicationStatementRepeat.medication.reference.replace\('Medication/', ''\)\).code.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\) ,%MedicationStatementRepeat.medication.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\)\)\)
```
      )

      id :smart_health_checks_v040_medication_statement_form_item_recorded_medications_medication_test

      def scratch_resources
        scratch[:medication_statement_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "iif(%MedicationStatementRepeat.medication.reference.replace('#', '') in %medicationsFromContained.id, %medicationsFromContained.where(id = %MedicationStatementRepeat.medication.reference.replace('#', '')).code.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first()), iif(%MedicationStatementRepeat.medication.reference.replace('Medication/', '') in %medicationsFromRef.id , %medicationsFromRef.where(id = %MedicationStatementRepeat.medication.reference.replace('Medication/', '')).code.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first()) ,%MedicationStatementRepeat.medication.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first())))",
          source: "MedicationStatement",
          query: "MedicationStatement?patient={{%patient.id}}&status=active&_include=MedicationStatement:medication",
          variables: [
            { name: "medicationsFromContained", expression: "%MedicationStatement.entry.resource.contained.ofType(Medication).where(id in %MedicationStatement.entry.resource.medication.select(reference.replace('#', '')))" },
            { name: "medicationsFromRef", expression: "%MedicationStatement.entry.resource.ofType(Medication).where(id in %MedicationStatement.entry.resource.medication.select(reference.replace('Medication/', '')))" },
            { name: "MedicationStatementRepeat", expression: "%MedicationStatement.entry.resource.ofType(MedicationStatement)" }
          ]
        )
      end
    end
  end
end
