require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemAdditionalDiabetesDetailsUacrTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Additional diabetes details > uACR"
      description %(
Form item **Additional diabetes details > uACR**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%uacrDecimalPrepop
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_uacr_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%uacrDecimalPrepop",
          source: "ObsuACR",
          query: "Observation?code=32294-1&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsuACRLatest", expression: "%ObsuACR.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "uacrDecimalPrepop", expression: "%ObsuACRLatest.where(effective > (now() - 18 months)).value.value" }
          ]
        )
      end
    end
  end
end
