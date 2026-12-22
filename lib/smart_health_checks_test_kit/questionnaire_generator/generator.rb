# frozen_string_literal: true

require 'erb'
require 'inferno_suite_generator'
require 'yaml'
require_relative '../questionnaire_tests/latest_completed_health_check_search_test'
require_relative 'group_template'
require_relative 'item_call'
require_relative 'item_catalogue'
require_relative 'item_texts'
require_relative 'list_check'
require_relative 'test_file'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Adds a test per questionnaire item to the suite group the item belongs to. Registered in config.basic.json at
    # the generator's patch step, so the tests follow the group's own tests and an error stops the generation.
    class Generator
      # Goes before the QuestionnaireResponse item tests, which also read its results.
      LATEST_COMPLETED_SEARCH = TestFile::Content.new(
        name: 'Latest completed health check search',
        title: 'Server returns completed health checks for QuestionnaireResponse search by patient + questionnaire + status',
        description: <<~DESCRIPTION.strip,
          Searches QuestionnaireResponse by `patient`, `questionnaire=#{LatestCompletedHealthCheckSearchTest::HEALTH_CHECK_QUESTIONNAIRE}` and `status=completed` for each patient, as the health check form does to find the date of the last completed health check. The QuestionnaireResponse item tests after this one also read the results.

          This test is optional, because the IG's CapabilityStatement does not list this combination of search parameters. It skips when the server returns no completed health check.
        DESCRIPTION
        call: ItemCall::Call.new(module_name: 'SmartHealthChecksTestKit::LatestCompletedHealthCheckSearchTest',
                                 require_path: 'questionnaire_tests/latest_completed_health_check_search_test',
                                 method: :perform_latest_completed_health_check_search, inputs: [:patient_ids])
      )

      def self.generate(ig_metadata, base_output_dir, template_path, ig_resources)
        new(ig_metadata:, base_output_dir:, template_path:, ig_resources:).generate
      end

      def initialize(ig_metadata:, base_output_dir:, template_path:, ig_resources:)
        @ig_metadata = ig_metadata
        @base_output_dir = base_output_dir
        @template = ERB.new(File.read(template_path), trim_mode: '-')
        @ig_resources = ig_resources
      end

      def generate
        ListCheck.new(@ig_resources).run
        items = ItemCatalogue.new(ig_resources: @ig_resources, groups: suite_groups).items
        texts = in_list_order(ItemTexts.new(items:, ig_resources: @ig_resources).texts)
        add_test(response_group, LATEST_COMPLETED_SEARCH)
        texts.each { |text| add_item_test(text) }
      end

      private

      def suite_groups
        config = Registry.get(:config_keeper)
        @ig_metadata.ordered_groups.compact.reject { |group| config.exclude_resource?(group.profile_url, group.resource) }
      end

      def response_group
        suite_groups.find { |group| group.resource == 'QuestionnaireResponse' } or
          raise 'No suite group for QuestionnaireResponse to put the latest completed health check search in'
      end

      def in_list_order(texts)
        listed = YAML.load_file(ItemTexts::NAMES_FILE).values.flat_map(&:keys)
        texts.each_with_index.sort_by do |text, index|
          [QUESTIONNAIRE_IDS.index(text.item.form.root['id']), listed.index(text.item.override_id) || listed.size, index]
        end.map(&:first)
      end

      def add_item_test(text)
        item = text.item
        content = TestFile::Content.new(name: test_name(text), title: text.title, description: text.description,
                                        call: ItemCall.new(item).call, optional: ItemOverrides::OPTIONAL.include?(item.override_id))
        add_test(item.group, content, kind: GroupTemplate::FORM_ITEM, form: item.form)
      end

      def test_name(text)
        form_id = text.item.form.root['id'].underscore unless text.item.health_check?
        ['Form item', form_id, text.label].compact.join(' ')
      end

      def add_test(group, content, **recorded)
        file = TestFile.new(group:, ig_metadata: @ig_metadata, base_output_dir: @base_output_dir, content:)
        raise "Questionnaire tests #{file.id} in #{group.title} share an id" if group.tests.to_a.any? { |own| own[:id] == file.id }

        file.write(@template)
        group.add_test(id: file.id, file_name: file.file_name, **recorded)
      end
    end
  end
end
