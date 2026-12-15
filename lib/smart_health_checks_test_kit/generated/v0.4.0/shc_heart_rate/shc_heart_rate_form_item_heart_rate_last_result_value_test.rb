require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeartRateFormItemHeartRateLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Heart rate > Last result value"
      description %(
Form item **Heart rate > Last result value**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHeartRateValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_heart_rate_form_item_heart_rate_last_result_value_test

      def scratch_resources
        scratch[:shc_heart_rate_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHeartRateValue",
          source: "ObsHeartRate",
          query: "Observation?code=8867-4&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHeartRateLatest", expression: "%ObsHeartRate.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsHeartRateValue", expression: "%ObsHeartRateLatest.value.where(exists(system='http://unitsofmeasure.org' and code='/min')).value" }
          ]
        )
      end
    end
  end
end
