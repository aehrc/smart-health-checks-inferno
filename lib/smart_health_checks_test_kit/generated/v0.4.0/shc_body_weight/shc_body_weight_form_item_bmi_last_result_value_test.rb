require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyWeightFormItemBmiLastResultValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can use Body Height value (Quantity) and Body Weight value (Quantity) to calculate BMI > Last result value"
      description %(
Form item **BMI > Last result value**, in the Examination section.
The form calculates it with this FHIRPath expression:

```
\(%ObsBodyWeightValue/\(\(%ObsBodyHeightValue/100\).power\(2\)\)\).round\(1\)
```

The test checks pairs of results of one patient, each pair on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_weight_form_item_bmi_last_result_value_test

      def scratch_resources
        scratch[:shc_body_weight_resources] ||= {}
      end

      run do
        perform_paired_populate_test(
          expression: "(%ObsBodyWeightValue/((%ObsBodyHeightValue/100).power(2))).round(1)",
          own: { source: "ObsBodyWeight", query: "Observation?code=29463-7&_sort=-date&patient={{%patient.id}}" },
          earlier: { source: "ObsBodyHeight", query: "Observation?code=8302-2&_sort=-date&patient={{%patient.id}}", scratch_key: :shc_body_height_resources, group: "Observation Body Height" },
          variables: [
            { name: "ObsBodyHeightLatest", expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsBodyWeightLatest", expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsBodyHeightValue", expression: "%ObsBodyHeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" },
            { name: "ObsBodyWeightValue", expression: "%ObsBodyWeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='kg')).value" }
          ]
        )
      end
    end
  end
end
