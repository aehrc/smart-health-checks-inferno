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
        [{ title: 'FHIR API', test_ids: api_ids }, { title: 'Form items', test_ids: form_item_ids }]
      end

      private

      def form_item?(test_id)
        test_id.to_s.include?('_form_item_')
      end
    end

    InfernoSuiteGenerator::Generator::GroupGenerator.prepend(GroupTemplate)
  end
end
