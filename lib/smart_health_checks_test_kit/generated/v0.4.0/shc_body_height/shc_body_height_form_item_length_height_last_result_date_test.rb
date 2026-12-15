require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyHeightFormItemLengthHeightLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Length/Height > Last result date"
      description %(
Form item **Length/Height > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsBodyHeightLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_height_form_item_length_height_last_result_date_test

      def scratch_resources
        scratch[:shc_body_height_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsBodyHeightLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsBodyHeight",
          query: "Observation?code=8302-2&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBodyHeightLatest", expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
