require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyHeightFormItemCvdRiskHeightTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate Patient.birthDate (date), value (Quantity) and effective (dateTime) in CVD risk > Height"
      description %(
Form item **CVD risk > Height**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
iif\(%height.exists\(\) and %CVDHeightNewResultDate.toDate\(\) > \(%patient.birthDate + 18 years\), \(%height/100\).round\(2\), %bmiHeightDecimalPrepop\)
```

The test checks pairs of results of one patient, each pair on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_height_form_item_cvd_risk_height_test

      def scratch_resources
        scratch[:shc_body_height_resources] ||= {}
      end

      run do
        perform_paired_populate_test(
          expression: "iif(%height.exists() and %CVDHeightNewResultDate.toDate() > (%patient.birthDate + 18 years), (%height/100).round(2), %bmiHeightDecimalPrepop)",
          own: { source: "ObsBodyHeight", query: "Observation?code=8302-2&_sort=-date&patient={{%patient.id}}" },
          earlier: { source: "patient", type: "Patient", scratch_key: :patient_resources, group: "Patient" },
          variables: [
            { name: "ObsBodyHeightLatest", expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "height", expression: "repeat(item).where(linkId='obs-height-newresult').answer.value" },
            { name: "CVDHeightNewResultDate", expression: "repeat(item).where(linkId='obs-height-newdate').answer.value" },
            { name: "bmiHeightDecimalPrepop", expression: "%ObsBodyHeightLatest.where(effective > (%patient.birthDate + 18 years)).value.value/100" }
          ]
        )
      end
    end
  end
end
