require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcWaistCircumferenceFormItemWaistCircumferenceLastResultDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Waist circumference > Last result date"
      description %(
Form item **Waist circumference > Last result date**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsWaistCircumferenceLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_waist_circumference_form_item_waist_circumference_last_result_date_test

      def scratch_resources
        scratch[:shc_waist_circumference_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsWaistCircumferenceLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsWaistCircumference",
          query: "Observation?code=8280-0&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsWaistCircumferenceLatest", expression: "%ObsWaistCircumference.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
