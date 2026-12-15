require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultFormItemAdditionalDiabetesDetailsGlycatedHaemoglobinHba1cTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate value (Quantity) in Additional diabetes details > Glycated haemoglobin (HbA1c)"
      description %(
Form item **Additional diabetes details > Glycated haemoglobin \(HbA1c\)**, in the Absolute cardiovascular disease risk calculation section.
The form pre-fills it with this FHIRPath expression:

```
%hba1cMmolDecimalPrepop
```

The test checks each fetched result on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
      )

      id :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_glycated_haemoglobin_hba1c_test

      def scratch_resources
        scratch[:shc_pathology_result_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%hba1cMmolDecimalPrepop",
          source: "ObsHbA1C",
          query: "Observation?code=59261-8&_sort=-date&patient={{%patient.id}}",
          variables: [
            { name: "ObsHbA1CLatest", expression: "%ObsHbA1C.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "hba1cMmolDecimalPrepop", expression: "%ObsHbA1CLatest.where(effective > (now() - 12 months)).value.value" }
          ]
        )
      end
    end
  end
end
