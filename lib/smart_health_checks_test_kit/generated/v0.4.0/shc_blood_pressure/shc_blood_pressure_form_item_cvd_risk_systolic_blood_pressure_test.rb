require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBloodPressureFormItemCvdRiskSystolicBloodPressureTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate component:SystolicBP.value (Quantity) and effective (dateTime) in CVD risk > Systolic blood pressure"
      description %(
Form item **CVD risk > Systolic blood pressure**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
iif\(%CVDSystolicBloodPressureValue.exists\(\) and %CVDSystolicBloodPressureDate.toDate\(\) > \(now\(\) - 2 years\), %CVDSystolicBloodPressureValue, iif\(%ObsBloodPressureSittingLatest.where\(effective > \(now\(\) - 2 years\)\).exists\(\), %ObsBloodPressureSittingLatest.component.where\(code.coding.exists\(code='407554009'\)\).value.value.round\(0\), %ObsBloodPressureLatest.where\(effective > \(now\(\) - 2 years\)\).component.where\(code.coding.exists\(code='271649006'\)\).value.value.round\(0\)\)\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_blood_pressure_form_item_cvd_risk_systolic_blood_pressure_test

      def scratch_resources
        scratch[:shc_blood_pressure_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "iif(%CVDSystolicBloodPressureValue.exists() and %CVDSystolicBloodPressureDate.toDate() > (now() - 2 years), %CVDSystolicBloodPressureValue, iif(%ObsBloodPressureSittingLatest.where(effective > (now() - 2 years)).exists(), %ObsBloodPressureSittingLatest.component.where(code.coding.exists(code='407554009')).value.value.round(0), %ObsBloodPressureLatest.where(effective > (now() - 2 years)).component.where(code.coding.exists(code='271649006')).value.value.round(0)))",
          source: "ObsBloodPressure",
          query: "Observation?code=85354-9&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBloodPressureSitting", expression: "{}" },
            { name: "ObsBloodPressureLatest", expression: "%ObsBloodPressure.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "CVDSystolicBloodPressureValue", expression: "repeat(item).where(linkId='bp-newbp-systolic').answer.value.round(0)" },
            { name: "CVDSystolicBloodPressureDate", expression: "repeat(item).where(linkId='bp-newbp-date').answer.value" },
            { name: "ObsBloodPressureSittingLatest", expression: "%ObsBloodPressureSitting.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
