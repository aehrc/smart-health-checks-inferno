require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcBodyHeightFormItemBmiNewResultTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can use Patient.birthDate (date), value (Quantity) and effective (dateTime) to calculate BMI > New result"
      description %(
Form item **BMI > New result**, in the Examination section.
The form calculates it with this FHIRPath expression:

```
\(%weight/\(\(iif\(%height.exists\(\), %height, %ObsBodyHeightValue.where\(%ObsBodyHeightDateString.toDate\(\) > \(%patient.birthDate + 18 years\)\)\)/100\).power\(2\)\)\).round\(1\)
```

The test checks pairs of results of one patient, each pair on its own, so it can pass on an older result where the form, which reads only the latest, would show nothing.
The weight typed into the form is a sample of 70 kg; the height comes from the server.
      )

      id :smart_health_checks_v040_shc_body_height_form_item_bmi_new_result_test

      def scratch_resources
        scratch[:shc_body_height_resources] ||= {}
      end

      run do
        perform_paired_populate_test(
          expression: "(%weight/((iif(%height.exists(), %height, %ObsBodyHeightValue.where(%ObsBodyHeightDateString.toDate() > (%patient.birthDate + 18 years)))/100).power(2))).round(1)",
          own: { source: "ObsBodyHeight", query: "Observation?code=8302-2&_sort=-date&patient={{%patient.id}}" },
          earlier: { source: "patient", type: "Patient", scratch_key: :patient_resources, group: "Patient" },
          variables: [
            { name: "ObsBodyHeightLatest", expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
            { name: "height", expression: "repeat(item).where(linkId='obs-height-newresult').answer.value" },
            { name: "weight", expression: "repeat(item).where(linkId='obs-weight-newresult').answer.value" },
            { name: "ObsBodyHeightValue", expression: "%ObsBodyHeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" },
            { name: "ObsBodyHeightDateString", expression: "%ObsBodyHeightLatest.effective.toString().substring(0,10)" }
          ],
          answers: { "obs-weight-newresult" => { "valueDecimal" => 70 } }
        )
      end
    end
  end
end
