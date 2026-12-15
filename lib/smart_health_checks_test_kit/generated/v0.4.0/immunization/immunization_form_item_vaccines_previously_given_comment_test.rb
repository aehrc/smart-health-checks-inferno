require_relative '../../../populate_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ImmunizationFormItemVaccinesPreviouslyGivenCommentTest < Inferno::Test
      include SmartHealthChecksTestKit::PopulateTest

      title "Can populate note.text (markdown) in Vaccines previously given > Comment"
      description %(
Form item **Vaccines previously given > Comment**, in the Immunisation section.
The form pre-fills it with this FHIRPath expression:

```
%ImmunizationRepeat.note.text.first\(\)
```
      )

      id :smart_health_checks_v040_immunization_form_item_vaccines_previously_given_comment_test

      def scratch_resources
        scratch[:immunization_resources] ||= {}
      end

      run do
        perform_populate_test(
          expression: "%ImmunizationRepeat.note.text.first()",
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
