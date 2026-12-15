require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemCholesterolRatioOfTotalCholesterolToHdlCholesterolTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can use value (Quantity) to calculate Cholesterol > Ratio of total cholesterol to HDL cholesterol"
      description %(
Form item **Cholesterol > Ratio of total cholesterol to HDL cholesterol**, in the Absolute cardiovascular disease risk calculation section.
The form calculates it with this FHIRPath expression:

```
%totalHDLRatioPrePop
```

The test checks pairs of results of one patient, each pair on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
The test calculates the ratio from a Total Cholesterol and an HDL Cholesterol result of one patient. It does not check the recorded ratio result the form falls back to.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_ratio_of_total_cholesterol_to_hdl_cholesterol_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_paired_populate_test(
          expression: "%totalHDLRatioPrePop",
          own: { source: "ObsTotalCholesterol", query: "Observation?code=14647-2&_sort=-date&patient={{%patient.id}}" },
          earlier: { source: "ObsHDLCholesterol", query: "Observation?code=14646-4&_sort=-date&patient={{%patient.id}}", scratch_key: :shc_pathology_result_resources, group: "Observation Pathology Result" },
          variables: [
            { name: "ObsTotalCholHDLRatio", expression: "{}" },
            { name: "ObsTotalCholesterolLatest", expression: "%ObsTotalCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsHDLCholesterolLatest", expression: "%ObsHDLCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsTotalCholHDLRatioLatest", expression: "%ObsTotalCholHDLRatio.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "totalHDLRatioPrePop", expression: "iif(%ObsTotalCholesterolLatest.where(effective > (now() - 5 years)).exists() and %ObsHDLCholesterolLatest.where(effective > (now() - 5 years)).exists(), (%ObsTotalCholesterolLatest.value.value/%ObsHDLCholesterolLatest.value.value).round(2), %ObsTotalCholHDLRatioLatest.where(effective > (now() - 5 years)).value.value.round(2))" }
          ]
        )
      end
    end
  end
end
