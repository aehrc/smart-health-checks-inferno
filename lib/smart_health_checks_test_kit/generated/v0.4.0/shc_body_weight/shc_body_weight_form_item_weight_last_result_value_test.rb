require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyWeightFormItemWeightLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Weight > Last result value"
      description %(
Form item **Weight > Last result value**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsBodyWeightValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_weight_form_item_weight_last_result_value_test

      def scratch_resources
        scratch[:shc_body_weight_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsBodyWeightValue",
          source: "ObsBodyWeight",
          query: "Observation?code=29463-7&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBodyWeightLatest", expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsBodyWeightValue", expression: "%ObsBodyWeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='kg')).value" }
          ]
        )
      end
    end
  end
end
