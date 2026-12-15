require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemCholesterolHdlCholesterolTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Cholesterol > HDL Cholesterol"
      description %(
Form item **Cholesterol > HDL Cholesterol**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHDLCholesterolLatestCurrent.value.value
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_hdl_cholesterol_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHDLCholesterolLatestCurrent.value.value",
          source: "ObsHDLCholesterol",
          query: "Observation?code=14646-4&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHDLCholesterolLatest", expression: "%ObsHDLCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsHDLCholesterolLatestCurrent", expression: "%ObsHDLCholesterolLatest.where(effective > (now() - 5 years))" }
          ]
        )
      end
    end
  end
end
