require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeadCircumferenceFormItemHeadCircumferenceLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Head circumference > Last result date"
      description %(
Form item **Head circumference > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHeadCircumferenceLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_head_circumference_form_item_head_circumference_last_result_date_test

      def scratch_resources
        scratch[:shc_head_circumference_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHeadCircumferenceLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsHeadCircumference",
          query: "Observation?code=9843-4&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHeadCircumferenceLatest", expression: "%ObsHeadCircumference.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
