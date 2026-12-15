require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcSmokingStatusFormItemLastStatusDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate effective (dateTime) in Last status date"
      description %(
Form item **Last status date**, in the Substance use, including tobacco section.
The form pre-fills it with this FHIRPath expression:

```
%ObsTobaccoSmokingStatusLatest.effective.toString\(\).substring\(0,10\).toDate\(\)
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_smoking_status_form_item_last_status_date_test

      def scratch_resources
        scratch[:shc_smoking_status_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ObsTobaccoSmokingStatusLatest.effective.toString().substring(0,10).toDate()",
          source: "ObsTobaccoSmokingStatus",
          query: "Observation?code=1747861000168109&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsTobaccoSmokingStatusLatest", expression: "%ObsTobaccoSmokingStatus.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
          ]
        )
      end
    end
  end
end
