require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemCholesterolTotalCholesterolTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Cholesterol > Total Cholesterol"
      description %(
Form item **Cholesterol > Total Cholesterol**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%ObsTotalCholesterolLatestCurrent.value.value
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_total_cholesterol_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsTotalCholesterolLatestCurrent.value.value",
          source: "ObsTotalCholesterol",
          query: "Observation?code=14647-2&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsTotalCholesterolLatest", expression: "%ObsTotalCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsTotalCholesterolLatestCurrent", expression: "%ObsTotalCholesterolLatest.where(effective > (now() - 5 years))" }
          ]
        )
      end
    end
  end
end
