# frozen_string_literal: true

require 'fileutils'
require 'inferno_suite_generator'
require 'pathname'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # One generated questionnaire test file in a suite group's folder, rendered from the generator's template.
    class TestFile
      Naming = InfernoSuiteGenerator::Generator::Naming
      KIT_DIR = File.expand_path('..', __dir__)

      # `name` gives the test's id and class name, so it must be unique in the group.
      Content = Data.define(:name, :title, :description, :call, :optional) do
        def initialize(name:, title:, description:, call:, optional: false)
          super
        end
      end

      def initialize(group:, ig_metadata:, base_output_dir:, content:)
        @group = group
        @ig_metadata = ig_metadata
        @base_output_dir = base_output_dir
        @content = content
        @slug = content.name.downcase.gsub(/[^a-z0-9]+/, '_').delete_prefix('_').delete_suffix('_')
      end

      def id
        "#{@ig_metadata.ig_test_id_prefix}_#{@group.reformatted_version}_#{profile}_#{@slug}_test"
      end

      def file_name
        "#{profile}_#{@slug}_test.rb"
      end

      def write(template)
        FileUtils.mkdir_p(directory)
        File.write(File.join(directory, file_name), template.result(binding))
      end

      private

      def title
        @content.title
      end

      def call
        @content.call
      end

      def optional?
        @content.optional
      end

      def profile
        Naming.snake_case_for_profile(@group)
      end

      def directory
        File.join(@base_output_dir, profile)
      end

      def suite_module_name
        Registry.get(:config_keeper).suite_module_name
      end

      def module_name
        "#{@ig_metadata.ig_module_name_prefix}#{@group.reformatted_version.upcase}"
      end

      def class_name
        "#{Naming.upper_camel_case_for_profile(@group)}#{@slug.camelize}Test"
      end

      def scratch_key
        "#{profile}_resources" if call.reads_fetched_resources?
      end

      # Relative, so the test loads wherever the suite is generated.
      def require_path
        Pathname(File.join(KIT_DIR, call.require_path)).relative_path_from(File.expand_path(directory)).to_s
      end

      # The description goes in a %() literal.
      def description
        @content.description.gsub(/[\\()]|#[{@$]/) { |match| "\\#{match}" }
      end

      def call_text
        case call.argument
        when Symbol then "#{call.method} #{call.argument.inspect}"
        when Hash then "#{call.method}(\n#{keyword_arguments(call.argument, 10)}\n        )"
        else call.method.to_s
        end
      end

      def keyword_arguments(arguments, indent)
        arguments.map { |key, value| "#{' ' * indent}#{key}: #{literal(value, indent)}" }.join(",\n")
      end

      def literal(value, indent)
        case value
        when Array
          return '[]' if value.empty?

          entries = value.map { |entry| "#{' ' * (indent + 2)}#{literal(entry, indent + 2)}" }
          "[\n#{entries.join(",\n")}\n#{' ' * indent}]"
        when Hash then "{ #{value.map { |key, entry| "#{hash_key(key)}#{literal(entry, indent)}" }.join(', ')} }"
        else value.inspect
        end
      end

      def hash_key(key)
        key.is_a?(Symbol) ? "#{key}: " : "#{key.inspect} => "
      end
    end
  end
end
