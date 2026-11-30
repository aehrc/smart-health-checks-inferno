# frozen_string_literal: true

require 'inferno_suite_generator/test_modules/must_support_test'
require 'inferno_suite_generator/core/group_metadata'

module SmartHealthChecksTestKit
  module SmartHealthChecksV040
    class QuestionnaireResponseMustSupportTest < Inferno::Test
      include InfernoSuiteGenerator::MustSupportTest

      title 'All must support elements are provided in the QuestionnaireResponse resources returned'
      description %(
        Smart Health Checks Responders SHALL be capable of populating all data elements as
        part of the query results as specified by the Smart Health Checks Server Capability
        Statement. This test will look through the QuestionnaireResponse resources
        found previously for the following must support elements:

        * QuestionnaireResponse.author
        * QuestionnaireResponse.authored
        * QuestionnaireResponse.encounter
        * QuestionnaireResponse.id
        * QuestionnaireResponse.item
        * QuestionnaireResponse.item.item
        * QuestionnaireResponse.item.item.item
        * QuestionnaireResponse.item.item.item.answer
        * QuestionnaireResponse.item.item.item.answer.value[x]
        * QuestionnaireResponse.item.item.item.item
        * QuestionnaireResponse.item.item.item.item.answer
        * QuestionnaireResponse.item.item.item.item.answer.value[x]
        * QuestionnaireResponse.item.item.item.item.item
        * QuestionnaireResponse.item.item.item.item.item.answer
        * QuestionnaireResponse.item.item.item.item.item.answer.value[x]
        * QuestionnaireResponse.item.item.item.item.item.item
        * QuestionnaireResponse.item.item.item.item.item.item.answer
        * QuestionnaireResponse.item.item.item.item.item.item.answer.value[x]
        * QuestionnaireResponse.item.item.item.item.item.item.linkId
        * QuestionnaireResponse.item.item.item.item.item.item.text
        * QuestionnaireResponse.item.item.item.item.item.linkId
        * QuestionnaireResponse.item.item.item.item.item.text
        * QuestionnaireResponse.item.item.item.item.linkId
        * QuestionnaireResponse.item.item.item.item.text
        * QuestionnaireResponse.item.item.item.linkId
        * QuestionnaireResponse.item.item.item.text
        * QuestionnaireResponse.item.item.linkId
        * QuestionnaireResponse.item.item.text
        * QuestionnaireResponse.item.linkId
        * QuestionnaireResponse.questionnaire
        * QuestionnaireResponse.questionnaire.extension:questionnaireDisplay
        * QuestionnaireResponse.status
        * QuestionnaireResponse.subject
        * QuestionnaireResponse.text
      )

      id :smart_health_checks_v040_questionnaire_response_must_support_test

      def resource_type
        'QuestionnaireResponse'
      end

      def self.metadata
        @metadata ||= InfernoSuiteGenerator::Generator::GroupMetadata.new(YAML.load_file(File.join(__dir__, 'metadata.yml'), aliases: true))
      end

      def scratch_resources
        scratch[:questionnaire_response_resources] ||= {}
      end

      run do
        perform_must_support_test(all_scratch_resources)
      end
    end
  end
end
