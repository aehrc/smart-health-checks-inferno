require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ImmunizationFormItemVaccinesPreviouslyGivenAdministrationDateTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate occurrence (dateTime) in Vaccines previously given > Administration date"
      description %(
Form item **Vaccines previously given > Administration date**, in the Immunisation section.
The form pre-fills it with this FHIRPath expression:

```
%ImmunizationRepeat.occurrence.ofType\(dateTime\).toString\(\).substring\(0,10\).toDate\(\)
```
      )

      id :smart_health_checks_v040_immunization_form_item_vaccines_previously_given_administration_date_test

      def scratch_resources
        scratch[:immunization_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ImmunizationRepeat.occurrence.ofType(dateTime).toString().substring(0,10).toDate()",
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
