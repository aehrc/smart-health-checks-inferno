require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyWeightFormItemCvdRiskWeightTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) and effective (dateTime) in CVD risk > Weight"
      description %(
Form item **CVD risk > Weight**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
iif\(%weight.exists\(\) and %CVDWeightNewResultDate.toDate\(\) > \(now\(\) - 12 months\), %weight, %bmiWeightDecimalPrepop\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_body_weight_form_item_cvd_risk_weight_test

      def scratch_resources
        scratch[:shc_body_weight_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "iif(%weight.exists() and %CVDWeightNewResultDate.toDate() > (now() - 12 months), %weight, %bmiWeightDecimalPrepop)",
          source: "ObsBodyWeight",
          query: "Observation?code=29463-7&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsBodyWeightLatest", expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "weight", expression: "repeat(item).where(linkId='obs-weight-newresult').answer.value" },
            { name: "CVDWeightNewResultDate", expression: "repeat(item).where(linkId='obs-weight-newdate').answer.value" },
            { name: "bmiWeightDecimalPrepop", expression: "%ObsBodyWeightLatest.where(effective > (now() - 12 months)).value.value" }
          ]
        )
      end
    end
  end
end
