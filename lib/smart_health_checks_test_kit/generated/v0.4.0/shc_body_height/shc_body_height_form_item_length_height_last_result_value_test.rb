require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyHeightFormItemLengthHeightLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Length/Height > Last result value"
      description %(
Form item **Length/Height > Last result value**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsBodyHeightValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_height_form_item_length_height_last_result_value_test

      def scratch_resources
        scratch[:shc_body_height_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsBodyHeightValue",
          source: "ObsBodyHeight",
          query: "Observation?code=8302-2&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBodyHeightLatest", expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsBodyHeightValue", expression: "%ObsBodyHeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" }
          ]
        )
      end
    end
  end
end
