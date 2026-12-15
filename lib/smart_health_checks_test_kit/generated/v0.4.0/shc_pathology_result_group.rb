require 'inferno_suite_generator/core/ig_demodata'
require 'inferno_suite_generator/core/group_metadata'
require_relative 'shc_pathology_result/shc_pathology_result_patient_search_test'
require_relative 'shc_pathology_result/shc_pathology_result_code_search_test'
require_relative 'shc_pathology_result/shc_pathology_result_patient_code_search_test'
require_relative 'shc_pathology_result/shc_pathology_result_validation_test'
require_relative 'shc_pathology_result/shc_pathology_result_must_support_test'
require_relative 'shc_pathology_result/shc_pathology_result_reference_resolution_test'
require_relative 'shc_pathology_result/shc_pathology_result_create_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_cholesterol_total_cholesterol_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_cholesterol_hdl_cholesterol_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_cholesterol_ratio_of_total_cholesterol_to_hdl_cholesterol_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_additional_diabetes_details_glycated_haemoglobin_hba1c_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_additional_diabetes_details_uacr_test'
require_relative 'shc_pathology_result/shc_pathology_result_form_item_additional_diabetes_details_egfr_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ShcPathologyResultGroup < Inferno::TestGroup
      title 'Observation Pathology Result Tests'
      short_description 'Verify support for the server capabilities required by the Smart Health Checks Pathology Result.'
      description %(
  # Background

The Smart Health Checks Observation Pathology Result sequence verifies that the system under test is
able to provide correct responses for Observation queries. These queries
must contain resources conforming to the Smart Health Checks Pathology Result as
specified in the Smart Health Checks v0.4.0 Implementation Guide.

# Testing Methodology
## Searching
This test sequence will first perform each required search associated
with this resource. This sequence will perform searches with the
following parameters:

* patient + code

### Search Parameters
The first search uses the selected patient(s) from the prior launch sequence. Any subsequent searches will look for its parameter values from the results of the first search. For example, the `identifier` search in the patient sequence is performed by looking for an existing `Patient.identifier` from any of the resources returned in the `_id` search. If a value cannot be found this way, the search is skipped.

### Search Validation
Inferno will retrieve up to the first 20 bundle pages of the reply for
Observation resources and save them for subsequent tests. Each of
these resources is then checked to see if it matches the searched
parameters in accordance with [FHIR search
guidelines](https://www.hl7.org/fhir/search.html). The test will fail,
for example, if a Patient search for `gender=male` returns a `female`
patient.


## Must Support
Each profile contains elements marked as "must support". This test
sequence expects to see each of these elements at least once. If at
least one cannot be found, the test will fail. The test will look
through the Observation resources found in the first test for these
elements.

## Profile Validation
Each resource returned from the first search is expected to conform to
the [Smart Health Checks Pathology Result](https://smartforms.csiro.au/ig/StructureDefinition/SHCPathologyResult). Each element is checked against
teminology binding and cardinality requirements.

Elements with a required binding are validated against their bound
ValueSet. If the code/system in the element is not part of the ValueSet,
then the test will fail.

## Reference Validation
At least one instance of each external reference in elements marked as
"must support" within the resources provided by the system must resolve.
The test will attempt to read each reference found and will fail if no
read succeeds.

      )

      id :smart_health_checks_v040_shc_pathology_result
      run_as_group

      def self.metadata
        @metadata ||= InfernoSuiteGenerator::Generator::GroupMetadata.new(YAML.load_file(File.join(__dir__, 'shc_pathology_result', 'metadata.yml'), aliases: true))
      end
  
      test from: :smart_health_checks_v040_shc_pathology_result_patient_search_test
      test from: :smart_health_checks_v040_shc_pathology_result_code_search_test
      test from: :smart_health_checks_v040_shc_pathology_result_patient_code_search_test
      test from: :smart_health_checks_v040_shc_pathology_result_validation_test
      test from: :smart_health_checks_v040_shc_pathology_result_must_support_test
      test from: :smart_health_checks_v040_shc_pathology_result_reference_resolution_test
      test from: :smart_health_checks_v040_shc_pathology_result_create_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_total_cholesterol_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_hdl_cholesterol_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_cholesterol_ratio_of_total_cholesterol_to_hdl_cholesterol_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_glycated_haemoglobin_hba1c_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_uacr_test
      test from: :smart_health_checks_v040_shc_pathology_result_form_item_additional_diabetes_details_egfr_test
    end
  end
end
