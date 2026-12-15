require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcSmokingStatusFormItemCvdRiskSmokingStatusTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (CodeableConcept) in CVD risk > Smoking status"
      description %(
Form item **CVD risk > Smoking status**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
iif\(%CVDSmokingStatusNew.exists\(\), %CVDSmokingStatusNew, %ObsTobaccoSmokingStatusLatest.value.coding.where\(system='http://snomed.info/sct'\).first\(\)\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_smoking_status_form_item_cvd_risk_smoking_status_test

      def scratch_resources
        scratch[:shc_smoking_status_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "iif(%CVDSmokingStatusNew.exists(), %CVDSmokingStatusNew, %ObsTobaccoSmokingStatusLatest.value.coding.where(system='http://snomed.info/sct').first())",
          source: "ObsTobaccoSmokingStatus",
          query: "Observation?code=1747861000168109&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsTobaccoSmokingStatusLatest", expression: "%ObsTobaccoSmokingStatus.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "CVDSmokingStatusNew", expression: "repeat(item).where(linkId='b639a3a8-f476-4cc8-b5c7-f5d2abb23511').answer.value" }
          ]
        )
      end
    end
  end
end
