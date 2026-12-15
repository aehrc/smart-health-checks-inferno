require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcSmokingStatusFormItemQuitStatusTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can use value (CodeableConcept) to show Quit status"
      description %(
Form item **Quit status**, in the Substance use, including tobacco section.
The form shows it when this FHIRPath expression is true:

```
%ObsTobaccoSmokingStatusValue.exists\(code = '8517006'\) or %resource.repeat\(item\).where\(linkId='b639a3a8-f476-4cc8-b5c7-f5d2abb23511'\).answer.value.exists\(code = '8517006'\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_smoking_status_form_item_quit_status_test

      def scratch_resources
        scratch[:shc_smoking_status_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsTobaccoSmokingStatusValue.exists(code = '8517006') or %resource.repeat(item).where(linkId='b639a3a8-f476-4cc8-b5c7-f5d2abb23511').answer.value.exists(code = '8517006')",
          source: "ObsTobaccoSmokingStatus",
          query: "Observation?code=1747861000168109&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsTobaccoSmokingStatusLatest", expression: "%ObsTobaccoSmokingStatus.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "ObsTobaccoSmokingStatusValue", expression: "%ObsTobaccoSmokingStatusLatest.value.coding.where(system='http://snomed.info/sct').first()" }
          ]
        )
      end
    end
  end
end
