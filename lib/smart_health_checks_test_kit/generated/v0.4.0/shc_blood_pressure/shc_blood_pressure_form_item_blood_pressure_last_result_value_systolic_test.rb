require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBloodPressureFormItemBloodPressureLastResultValueSystolicTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate component:SystolicBP.value (Quantity) in Blood pressure > Last result value systolic"
      description %(
Form item **Blood pressure > Last result value systolic**, in the Examination section.
The form pre-fills it with this FHIRPath expression:

```
%ObsBloodPressureLatest.component.where\(code.coding.exists\(code='8480-6'\)\).value.value.round\(0\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_blood_pressure_form_item_blood_pressure_last_result_value_systolic_test

      def scratch_resources
        scratch[:shc_blood_pressure_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsBloodPressureLatest.component.where(code.coding.exists(code='8480-6')).value.value.round(0)",
          source: "ObsBloodPressure",
          query: "Observation?code=85354-9&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBloodPressureLatest", expression: "%ObsBloodPressure.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
