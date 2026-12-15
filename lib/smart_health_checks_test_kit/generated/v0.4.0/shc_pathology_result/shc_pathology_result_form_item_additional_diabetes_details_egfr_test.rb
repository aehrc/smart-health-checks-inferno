require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemAdditionalDiabetesDetailsEgfrTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Additional diabetes details > eGFR"
      description %(
Form item **Additional diabetes details > eGFR**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%egfrDecimalPrepop
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_egfr_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%egfrDecimalPrepop",
          source: "ObseGFR",
          query: "Observation?code=62238-1&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObseGFRLatest", expression: "%ObseGFR.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "egfrDecimalPrepop", expression: "%ObseGFRLatest.where(effective > (now() - 12 months)).value.value" }
          ]
        )
      end
    end
  end
end
