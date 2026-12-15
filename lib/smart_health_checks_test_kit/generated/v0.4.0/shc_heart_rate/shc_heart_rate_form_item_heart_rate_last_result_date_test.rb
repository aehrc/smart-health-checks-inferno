require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeartRateFormItemHeartRateLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Heart rate > Last result date"
      description %(
Form item **Heart rate > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHeartRateLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_heart_rate_form_item_heart_rate_last_result_date_test

      def scratch_resources
        scratch[:shc_heart_rate_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHeartRateLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsHeartRate",
          query: "Observation?code=8867-4&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHeartRateLatest", expression: "%ObsHeartRate.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
