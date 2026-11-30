# frozen_string_literal: true

require 'inferno_suite_generator/test_modules/patch_test'
require 'inferno_suite_generator/core/group_metadata'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class ConditionFHIRPathJSONPatchTest < Inferno::Test
      include InfernoSuiteGenerator::PatchTest

      title '(SHALL) Server returns correct Condition resource from Condition patch interaction (FHIRPath Patch in JSON format)'
      description 'A server SHALL support the Condition patch interaction (FHIRPath Patch in JSON format).'

      id :smart_health_checks_v040_condition_fhirpath_json_patch_test

      def self.demodata
        @demodata ||= InfernoSuiteGenerator::Generator::IGDemodata.new(
          YAML.load_file(File.join(File.dirname(__dir__), 'demodata.yml'), aliases: true)
        )
      end

      def self.metadata
        @metadata ||= InfernoSuiteGenerator::Generator::GroupMetadata.new(YAML.load_file(File.join(__dir__, 'metadata.yml'), aliases: true))
      end

      def resource_type
        'Condition'
      end

      run do
        perform_fhirpath_patch_json_test
      end
    end
  end
end
