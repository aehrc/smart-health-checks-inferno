# frozen_string_literal: true

require 'inferno_suite_generator'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Writes a group that holds form item tests as two sub-groups: its FHIR API tests, then its form item tests.
    # Other groups keep the generator's own template, so a suite generated without the form item tests is unchanged.
    module GroupTemplate
      FILE = File.join(__dir__, 'group.rb.erb')

      def template
        test_id_list.any? { |id| form_item?(id) } ? File.read(FILE) : super
      end

      def sub_groups
        api_ids, form_item_ids = test_id_list.partition { |id| !form_item?(id) }
        [
          { id: 'fhir_api', title: 'FHIR API', test_ids: api_ids,
            description: 'Tests that send requests to the server and check the responses.' },
          { id: 'form_items', title: 'Form items', test_ids: form_item_ids,
            description: 'Tests that check whether the data fetched above can fill each health check form item. ' \
                         'They send no requests, except the create and update items, which repeat the result of the test above.' }
        ]
      end

      private

      def form_item?(test_id)
        test_id.to_s.include?('_form_item_')
      end
    end

    InfernoSuiteGenerator::Generator::GroupGenerator.prepend(GroupTemplate)
  end
end
