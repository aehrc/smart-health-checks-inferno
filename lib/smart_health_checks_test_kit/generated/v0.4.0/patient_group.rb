require 'inferno_suite_generator/core/ig_demodata'
require 'inferno_suite_generator/core/group_metadata'
require_relative 'patient/patient_read_test'
require_relative 'patient/patient_validation_test'
require_relative 'patient/patient_must_support_test'
require_relative 'patient/patient_form_item_name_test'
require_relative 'patient/patient_form_item_preferred_name_test'
require_relative 'patient/patient_form_item_administrative_gender_test'
require_relative 'patient/patient_form_item_date_of_birth_test'
require_relative 'patient/patient_form_item_age_test'
require_relative 'patient/patient_form_item_aboriginal_and_or_torres_strait_islander_status_test'
require_relative 'patient/patient_form_item_registered_for_closing_the_gap_pbs_co_payment_measure_ctg_test'
require_relative 'patient/patient_form_item_preferred_pronouns_test'
require_relative 'patient/patient_form_item_gender_identity_test'
require_relative 'patient/patient_form_item_sex_assigned_at_birth_test'
require_relative 'patient/patient_form_item_home_phone_test'
require_relative 'patient/patient_form_item_mobile_phone_test'
require_relative 'patient/patient_form_item_home_address_no_fixed_address_test'
require_relative 'patient/patient_form_item_home_address_street_address_test'
require_relative 'patient/patient_form_item_home_address_city_test'
require_relative 'patient/patient_form_item_home_address_state_test'
require_relative 'patient/patient_form_item_home_address_postcode_test'
require_relative 'patient/patient_form_item_postal_address_purpose_of_use_test'
require_relative 'patient/patient_form_item_postal_address_street_address_test'
require_relative 'patient/patient_form_item_postal_address_city_test'
require_relative 'patient/patient_form_item_postal_address_state_test'
require_relative 'patient/patient_form_item_postal_address_postcode_test'
require_relative 'patient/patient_form_item_emergency_contact_name_test'
require_relative 'patient/patient_form_item_emergency_contact_phone_test'
require_relative 'patient/patient_form_item_medicare_number_number_test'
require_relative 'patient/patient_form_item_medicare_number_reference_number_test'
require_relative 'patient/patient_form_item_medicare_number_expiry_test'
require_relative 'patient/patient_form_item_pensioner_card_number_test'
require_relative 'patient/patient_form_item_health_care_card_number_test'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class PatientGroup < Inferno::TestGroup
      title 'Patient Tests'
      short_description 'Verify support for the server capabilities required by the Smart Health Checks Patient.'
      description %(
  # Background

The Smart Health Checks Patient sequence verifies that the system under test is
able to provide correct responses for Patient queries. These queries
must contain resources conforming to the Smart Health Checks Patient as
specified in the Smart Health Checks v0.4.0 Implementation Guide.

# Testing Methodology


## Must Support
Each profile contains elements marked as "must support". This test
sequence expects to see each of these elements at least once. If at
least one cannot be found, the test will fail. The test will look
through the Patient resources found in the first test for these
elements.

## Profile Validation
Each resource returned from the first search is expected to conform to
the [Smart Health Checks Patient](https://smartforms.csiro.au/ig/StructureDefinition/SHCPatient). Each element is checked against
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

      id :smart_health_checks_v040_patient
      run_as_group

      def self.metadata
        @metadata ||= InfernoSuiteGenerator::Generator::GroupMetadata.new(YAML.load_file(File.join(__dir__, 'patient', 'metadata.yml'), aliases: true))
      end
  
      test from: :smart_health_checks_v040_patient_read_test
      test from: :smart_health_checks_v040_patient_validation_test
      test from: :smart_health_checks_v040_patient_must_support_test
      test from: :smart_health_checks_v040_patient_form_item_name_test
      test from: :smart_health_checks_v040_patient_form_item_preferred_name_test
      test from: :smart_health_checks_v040_patient_form_item_administrative_gender_test
      test from: :smart_health_checks_v040_patient_form_item_date_of_birth_test
      test from: :smart_health_checks_v040_patient_form_item_age_test
      test from: :smart_health_checks_v040_patient_form_item_aboriginal_and_or_torres_strait_islander_status_test
      test from: :smart_health_checks_v040_patient_form_item_registered_for_closing_the_gap_pbs_co_payment_measure_ctg_test
      test from: :smart_health_checks_v040_patient_form_item_preferred_pronouns_test
      test from: :smart_health_checks_v040_patient_form_item_gender_identity_test
      test from: :smart_health_checks_v040_patient_form_item_sex_assigned_at_birth_test
      test from: :smart_health_checks_v040_patient_form_item_home_phone_test
      test from: :smart_health_checks_v040_patient_form_item_mobile_phone_test
      test from: :smart_health_checks_v040_patient_form_item_home_address_no_fixed_address_test
      test from: :smart_health_checks_v040_patient_form_item_home_address_street_address_test
      test from: :smart_health_checks_v040_patient_form_item_home_address_city_test
      test from: :smart_health_checks_v040_patient_form_item_home_address_state_test
      test from: :smart_health_checks_v040_patient_form_item_home_address_postcode_test
      test from: :smart_health_checks_v040_patient_form_item_postal_address_purpose_of_use_test
      test from: :smart_health_checks_v040_patient_form_item_postal_address_street_address_test
      test from: :smart_health_checks_v040_patient_form_item_postal_address_city_test
      test from: :smart_health_checks_v040_patient_form_item_postal_address_state_test
      test from: :smart_health_checks_v040_patient_form_item_postal_address_postcode_test
      test from: :smart_health_checks_v040_patient_form_item_emergency_contact_name_test
      test from: :smart_health_checks_v040_patient_form_item_emergency_contact_phone_test
      test from: :smart_health_checks_v040_patient_form_item_medicare_number_number_test
      test from: :smart_health_checks_v040_patient_form_item_medicare_number_reference_number_test
      test from: :smart_health_checks_v040_patient_form_item_medicare_number_expiry_test
      test from: :smart_health_checks_v040_patient_form_item_pensioner_card_number_test
      test from: :smart_health_checks_v040_patient_form_item_health_care_card_number_test
    end
  end
end
