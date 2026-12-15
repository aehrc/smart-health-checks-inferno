require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientFormItemHealthCareCardNumberTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate identifier.value (string) in Health Care Card Number"
      description %(
Form item **Health Care Card Number**, in the Patient details section.
The form pre-fills it with this FHIRPath expression:

```
%patient.identifier.where\(type.coding.exists\(system='http://terminology.hl7.org/CodeSystem/v2-0203' and code='HC'\)\).value
```
      )

      id :smart_health_checks_v040_patient_form_item_health_care_card_number_test

      def scratch_resources
        scratch[:patient_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%patient.identifier.where(type.coding.exists(system='http://terminology.hl7.org/CodeSystem/v2-0203' and code='HC')).value",
          source: "patient",
          type: "Patient",
          variables: []
        )
      end
    end
  end
end
