require 'inferno_suite_generator/test_modules/update_test'
require 'inferno_suite_generator/core/group_metadata'
require 'inferno_suite_generator/utils/references_keeper'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class QuestionnaireResponseUPDATE_CREATEUpdateTest < Inferno::Test
      include InfernoSuiteGenerator::UpdateTest

      title '(MAY) Server returns correct QuestionnaireResponse resource from QuestionnaireResponse update interaction (Update (Create)).'
      description 'A server MAY support the QuestionnaireResponse update interaction (Update (Create)).'
      
      optional
      

      
      input :references_mapping_input,
            title: 'References Mapping',
            description: 'Mapping of references for the update resource. Format: ["Patient/patient_id1", "Encounter/encounter_id1"]',
            type: 'textarea',
            optional: true
      

      id :smart_health_checks_v040_questionnaire_response_update_new_update_test

        def resource_type
          'QuestionnaireResponse'
        end

      def self.demodata
        @demodata ||= InfernoSuiteGenerator::Generator::IGDemodata.new(
          YAML.load_file(File.join(File.dirname(__dir__), 'demodata.yml'), aliases: true)
        )
      end

      def self.metadata
        @metadata ||= InfernoSuiteGenerator::Generator::GroupMetadata.new(YAML.load_file(File.join(__dir__, 'metadata.yml'), aliases: true))
      end

      def references_keeper
        @references_keeper ||= InfernoSuiteGenerator::ReferencesKeeper.get_or_create_instance(url)
      end

      def resource_to_create_filter
        
        nil
        
      end

      run do
        perform_update_new_test
      end
    end
  end
end
