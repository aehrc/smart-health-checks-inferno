require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcWaistCircumferenceFormItemWaistCircumferenceLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Waist circumference > Last result value"
      description %(
Form item **Waist circumference > Last result value**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsWaistCircumferenceValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_waist_circumference_form_item_waist_circumference_last_result_value_test

      def scratch_resources
        scratch[:shc_waist_circumference_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsWaistCircumferenceValue",
          source: "ObsWaistCircumference",
          query: "Observation?code=8280-0&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsWaistCircumferenceLatest", expression: "%ObsWaistCircumference.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsWaistCircumferenceValue", expression: "%ObsWaistCircumferenceLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" }
          ]
        )
      end
    end
  end
end
