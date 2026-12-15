require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyWeightFormItemWeightLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Weight > Last result date"
      description %(
Form item **Weight > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsBodyWeightLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_weight_form_item_weight_last_result_date_test

      def scratch_resources
        scratch[:shc_body_weight_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsBodyWeightLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsBodyWeight",
          query: "Observation?code=29463-7&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBodyWeightLatest", expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
