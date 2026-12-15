require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeartRhythmFormItemHeartRhythmLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Heart rhythm > Last result date"
      description %(
Form item **Heart rhythm > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHeartRhythmLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_heart_rhythm_form_item_heart_rhythm_last_result_date_test

      def scratch_resources
        scratch[:shc_heart_rhythm_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHeartRhythmLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsHeartRhythm",
          query: "Observation?code=364074009&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHeartRhythmLatest", expression: "%ObsHeartRhythm.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
