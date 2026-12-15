require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemRegisteredForClosingTheGapPbsCoPaymentMeasureCtgTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate closingTheGapRegistration (boolean) in Registered for Closing the Gap PBS Co-payment Measure (CTG)"
      description %(
Form item **Registered for Closing the Gap PBS Co-payment Measure \(CTG\)**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.extension.where\(url='http://hl7.org.au/fhir/StructureDefinition/closing-the-gap-registration'\).value
```
      )

      id :smart_health_checks_v040_patient_form_item_registered_for_closing_the_gap_pbs_co_payment_measure_ctg_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.extension.where(url='http://hl7.org.au/fhir/StructureDefinition/closing-the-gap-registration').value",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
