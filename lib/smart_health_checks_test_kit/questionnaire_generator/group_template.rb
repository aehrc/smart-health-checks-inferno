# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative 'questionnaire_ids'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Writes a group that holds form item tests as two sub-groups: its FHIR API tests, then its form item tests, which
    # sit in a further sub-group per form when the suite covers several.
    # Other groups keep the generator's own template, so a suite generated without the form item tests is unchanged.
    module GroupTemplate
      FILE = File.join(__dir__, 'group.rb.erb')
      # The kind the generator records a form item test under in its group's metadata, with the test's `form`.
      FORM_ITEM = 'form_item'

      # What each kind of form item test checks, for the description of a group that has that kind.
      METHODOLOGY = {
        populate: "- **Can populate**: evaluates the item's FHIRPath expression on each fetched resource that matches the " \
                  "form's query. Passes when it gives a value for at least one; skips when the data cannot fill the item.",
        show: "- **Can show**: passes when the form's condition for showing the item is true for at least one fetched " \
              'resource; skips otherwise.',
        create: "- **Can create**: repeats the result of this group's create test, which sends a sample from the test " \
                "kit's data, not the form's own output.",
        update: "- **Can update**: repeats the result of this group's FHIRPath Patch test, which sends a sample patch, " \
                "not the form's own output."
      }.freeze

      def template
        test_id_list.any? { |id| form(id) } ? File.read(FILE) : super
      end

      def description
        kinds = test_id_list.filter_map { |id| group_metadata.test_kind(id)[:item_kind] }.map { |kind| kind == :calculate ? :populate : kind }
        return super if kinds.empty?

        health_check = QuestionnaireGenerator.questionnaire_ids == [HEALTH_CHECK_ID]
        <<~MARKDOWN
          #{super}
          ## Form Items
          The tests in the Form items sub-group check whether this server's data can be used by
          #{health_check ? 'the health check form' : 'the forms this suite covers'}. There is one test per form item that reads or writes
          this kind of resource. They send no requests: they use the resources fetched by this group's FHIR API tests
          in the same run, so run the whole group.

          #{METHODOLOGY.slice(*kinds).values.join("\n")}

          A skip means that the test data cannot fill the item, not that the server is wrong.
        MARKDOWN
      end

      def sub_groups
        form_item_ids, api_ids = test_id_list.partition { |id| form(id) }
        forms = QuestionnaireGenerator.questionnaire_ids.one? ? [] : form_sub_groups(form_item_ids)
        [
          { id: 'fhir_api', title: 'FHIR API', test_ids: api_ids, forms: [],
            description: 'Tests that send requests to the server and check the responses.' },
          { id: 'form_items', title: 'Form items', test_ids: forms.any? ? [] : form_item_ids, forms:,
            description: form_items_description(health_check: QuestionnaireGenerator.questionnaire_ids == [HEALTH_CHECK_ID]) }
        ]
      end

      private

      def form_sub_groups(form_item_ids)
        form_item_ids.group_by { |id| form(id) }.map do |form, test_ids|
          { id: QuestionnaireGenerator.form_sub_group_id(form.root['id']), title: form.title, test_ids:,
            position: QuestionnaireGenerator.questionnaire_ids.index(form.root['id']),
            description: form_description(form) }
        end
      end

      def form_description(form)
        [form.root['description'], form_items_description(health_check: form.root['id'] == HEALTH_CHECK_ID)].compact.join(' ')
      end

      def form_items_description(health_check:)
        "Tests that check whether the data fetched above can fill each #{'health check ' if health_check}form item. " \
          'They send no requests, except the create and update items, which repeat the result of the test above.'
      end

      def form(test_id)
        group_metadata.test_kind(test_id)[:form]
      end
    end

    InfernoSuiteGenerator::Generator::GroupGenerator.prepend(GroupTemplate)
  end
end
