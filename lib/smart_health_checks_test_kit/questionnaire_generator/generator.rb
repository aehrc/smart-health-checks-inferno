# frozen_string_literal: true

require 'erb'
require 'inferno_suite_generator'
require 'yaml'
require_relative 'item_call'
require_relative 'item_catalogue'
require_relative 'item_texts'
require_relative 'test_file'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Adds a test per questionnaire item to the suite group the item belongs to. Registered in config.basic.json at
    # the generator's patch step, so the tests follow the group's own tests and an error stops the generation.
    class Generator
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
        items = ItemCatalogue.new(ig_resources: @ig_resources, groups: suite_groups).items
        in_list_order(ItemTexts.new(items:, ig_resources: @ig_resources).texts).each { |text| add_item_test(text) }
      end

      private

      def suite_groups
        config = Registry.get(:config_keeper)
        @ig_metadata.ordered_groups.compact.reject { |group| config.exclude_resource?(group.profile_url, group.resource) }
      end

      def in_list_order(texts)
        listed = YAML.load_file(ItemTexts::NAMES_FILE).values.flat_map(&:keys)
        texts.each_with_index.sort_by { |text, index| [listed.index(text.item.link_id) || listed.size, index] }.map(&:first)
      end

      def add_item_test(text)
        add_test(text.item.group, TestFile::Content.new(name: text.label, title: text.title, description: text.description,
                                                        call: ItemCall.new(text.item).call))
      end

      def add_test(group, content)
        file = TestFile.new(group:, ig_metadata: @ig_metadata, base_output_dir: @base_output_dir, content:)
        raise "Questionnaire tests #{file.id} in #{group.title} share an id" if group.tests.to_a.any? { |own| own[:id] == file.id }

        file.write(@template)
        group.add_test(id: file.id, file_name: file.file_name)
      end
    end
  end
end
