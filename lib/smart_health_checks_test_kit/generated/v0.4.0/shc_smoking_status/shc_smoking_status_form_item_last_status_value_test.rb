require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcSmokingStatusFormItemLastStatusValueTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (CodeableConcept) in Last status value"
      description %(
Form item **Last status value**, in the Substance use, including tobacco section.
The form pre-fills it with this FHIRPath expression:

```
%ObsTobaccoSmokingStatusValue
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_smoking_status_form_item_last_status_value_test

      def scratch_resources
        scratch[:shc_smoking_status_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsTobaccoSmokingStatusValue",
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
