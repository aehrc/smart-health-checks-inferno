require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ImmunizationFormItemVaccinesPreviouslyGivenBatchNumberTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate lotNumber (string) in Vaccines previously given > Batch number"
      description %(
Form item **Vaccines previously given > Batch number**, in the Immunisation section.
The form pre-fills it with this FHIRPath expression:

```
%ImmunizationRepeat.lotNumber
```
      )

      id :smart_health_checks_v040_immunization_form_item_vaccines_previously_given_batch_number_test

      def scratch_resources
        scratch[:immunization_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ImmunizationRepeat.lotNumber",
          source: "Immunization",
          query: "Immunization?patient={{%patient.id}}&status=completed",
          variables: [
            { name: "ImmunizationRepeat", expression: "%Immunization.entry.resource" }
          ]
        )
      end
    end
  end
end
