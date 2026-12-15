require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ImmunizationFormItemVaccinesPreviouslyGivenVaccineTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate vaccineCode (CodeableConcept) in Vaccines previously given > Vaccine"
      description %(
Form item **Vaccines previously given > Vaccine**, in the Immunisation section.
The form pre-fills it with this FHIRPath expression:

```
%ImmunizationRepeat.vaccineCode.select\(\(coding.where\(system='http://snomed.info/sct'\) | coding.where\(system!='http://snomed.info/sct'\).first\(\) | text \).first\(\)\)
```
      )

      id :smart_health_checks_v040_immunization_form_item_vaccines_previously_given_vaccine_test

      def scratch_resources
        scratch[:immunization_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ImmunizationRepeat.vaccineCode.select((coding.where(system='http://snomed.info/sct') | coding.where(system!='http://snomed.info/sct').first() | text ).first())",
          source: "Immunization",
          query: "Immunization?patient={{%patient.id}}&status=completed",
          variables: [
            { name: "ImmunizationRepeat", expression: "%Immunization.entry.resource" }
          ]
        )
      end
    end
  end
end
