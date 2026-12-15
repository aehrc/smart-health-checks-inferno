require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcHeadCircumferenceFormItemHeadCircumferenceLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Head circumference > Last result value"
      description %(
Form item **Head circumference > Last result value**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsHeadCircumferenceValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_head_circumference_form_item_head_circumference_last_result_value_test

      def scratch_resources
        scratch[:shc_head_circumference_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsHeadCircumferenceValue",
          source: "ObsHeadCircumference",
          query: "Observation?code=9843-4&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHeadCircumferenceLatest", expression: "%ObsHeadCircumference.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsHeadCircumferenceValue", expression: "%ObsHeadCircumferenceLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" }
          ]
        )
      end
    end
  end
end
