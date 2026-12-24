# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative 'item_overrides'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The hand-written run-time module a questionnaire item test includes, and the call its run block makes.
    class ItemCall
      # `inputs` are the test inputs the module reads.
      Call = Data.define(:module_name, :require_path, :method, :argument, :inputs) do
        def initialize(module_name:, require_path:, method:, argument: nil, inputs: [])
          super
        end

        def reads_fetched_resources? = method != :repeat_result_of
      end

      POPULATE = ['SmartHealthChecksTestKit::PopulateTest', 'populate_test'].freeze
      REPEAT = ['SmartHealthChecksTestKit::RepeatResultTest', 'questionnaire_tests/repeat_result_test'].freeze
      # The built-in test of the group whose result a create or update test repeats.
      SOURCE_TESTS = { create: 'create', update: 'patch' }.freeze
      # The environment variables fhirpath-rb itself sets.
      FHIRPATH_RB_VARIABLES = %w[context resource ucum].freeze

      def initialize(item)
        @item = item
      end

      def call
        case @item.kind
        when :create, :update then repeat_call
        else populate_call
        end
      end

      private

      def repeat_call
        kind = SOURCE_TESTS.fetch(@item.kind)
        source = @item.group.find_test(kind)
        raise "Questionnaire item #{@item.link_id}: #{@item.group.title} has no #{kind} test to repeat" unless source

        Call.new(*REPEAT, :repeat_result_of, source[:id].to_sym)
      end

      def populate_call
        presence = ItemOverrides::PRESENCE_ONLY[@item.override_id]
        return Call.new(*POPULATE, :perform_presence_test, presence_arguments(presence[:paths])) if presence

        own, earlier = read_bindings
        return Call.new(*POPULATE, :perform_paired_populate_test, paired_arguments(own, earlier)) if earlier

        Call.new(*POPULATE, @item.kind == :show ? :perform_show_test : :perform_populate_test, populate_arguments(own))
      end

      def presence_arguments(paths)
        raise "Questionnaire item #{@item.link_id}: a presence test needs at least one element path" if paths.to_a.empty?

        { elements: paths, **resources(only_binding_in(@item.group)) }
      end

      def populate_arguments(own)
        raise "Questionnaire item #{@item.link_id}: only a paired test takes typed answers" if answers

        { expression: @item.expression, source: own.source, **resources(own), variables: variables([own]) }
      end

      def paired_arguments(own, earlier)
        arguments = { expression: @item.expression, own: { source: own.source, **resources(own) },
                      earlier: { source: earlier.source, **resources(earlier), scratch_key: scratch_key(earlier.group),
                                 group: earlier.group.title },
                      variables: variables([own, earlier]) }
        answers ? arguments.merge(answers:) : arguments
      end

      def answers
        ItemOverrides::SAMPLE_ANSWERS[@item.override_id]
      end

      # The binding of the test's own group and, for an item that pairs two results, the earlier one.
      def read_bindings
        paired = ItemOverrides::PAIRED_QUERIES[@item.override_id]
        return paired.map { |source| binding_of(source) } if paired

        [only_binding_in(@item.group), (only_binding_in(@item.earlier_group) if @item.earlier_group)]
      end

      def binding_of(source)
        @item.bindings.find { |binding| binding.source == source } or
          raise "Questionnaire item #{@item.link_id} reads no query #{source}"
      end

      def only_binding_in(group)
        bindings = @item.bindings.select { |binding| binding.group.equal?(group) }
        return bindings.first if bindings.one?

        raise "Questionnaire item #{@item.link_id} reads #{bindings.map(&:source).join(', ')} from #{group.title}: " \
              'list the two to pair in ItemOverrides::PAIRED_QUERIES'
      end

      def resources(binding)
        binding.query ? { query: binding.query } : { type: binding.group.resource }
      end

      # The form variables the expression reads, directly or through other variables; an inner definition of a name
      # hides an outer one, as at run time. A query or launch context the test does not bind, such as a query no suite
      # group serves, gives the form nothing.
      def variables(bound)
        read = read_names(@item.expression)
        unbound = read.to_a - definitions.keys - bound.map(&:source) - FHIRPATH_RB_VARIABLES
        unbound.map { |name| { name:, expression: '{}' } } +
          definitions.filter_map { |name, expression| { name:, expression: } if read.include?(name) }
      end

      def definitions
        @definitions ||= @item.variables.to_h { |variable| variable.values_at(:name, :expression) }
      end

      def read_names(expression, read = Set.new)
        InfernoSuiteGenerator::QuestionnaireUsage::Expression.new(expression).references.each do |name|
          next if read.include?(name)

          read << name
          read_names(definitions[name], read) if definitions.key?(name)
        end
        read
      end

      def scratch_key(group)
        :"#{InfernoSuiteGenerator::Generator::Naming.snake_case_for_profile(group)}_resources"
      end
    end
  end
end
