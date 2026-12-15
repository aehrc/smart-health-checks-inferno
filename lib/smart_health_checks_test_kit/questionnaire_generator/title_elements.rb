# frozen_string_literal: true

require 'fhirpath'
require 'inferno_suite_generator'
require_relative 'profile_elements'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The elements a questionnaire item's title names, per group. An element the form names only inside where(),
    # exists() or all() criteria just chooses the resource or repeat, so it is left out.
    class TitleElements
      CRITERIA = %w[where exists all].freeze
      CHAINS = %w[InvocationExpression IndexerExpression].freeze
      Syntax = InfernoSuiteGenerator::QuestionnaireUsage::Syntax

      def initialize(item, profile_elements)
        @item = item
        @profile_elements = profile_elements
        @criteria = Set.new
        @values = Set.new
        read_expressions
      end

      def by_group
        @item.bindings.group_by(&:group).to_h do |group, bindings|
          [group, of(group, bindings.flat_map(&:elements))]
        end
      end

      def of(group, paths)
        elements = paths.filter_map { |path| @profile_elements.element(group, path) }.uniq(&:path)
        named = elements.reject { |element| criterion?(element) }
        # An item that only tests for matching data, like `where(status='in-progress').exists()`, shows those criteria.
        named = elements if named.empty?
        named.reject { |element| named.any? { |other| other.path.start_with?("#{element.path}.") } }
      end

      private

      def criterion?(element)
        step = ProfileElements.steps(element.path).last
        @criteria.include?(step) && !@values.include?(step)
      end

      # The item's expression and, in turn, every variable it reads.
      def read_expressions
        @references = Set.new
        read = Set.new
        texts = [@item.expression].compact
        until texts.empty?
          texts.each { |text| walk(parse(text), false) }
          texts = variable_expressions(@references - read)
          read.merge(@references)
        end
      end

      def variable_expressions(names)
        @item.variables.select { |variable| names.include?(variable[:name]) }.map { |variable| variable[:expression] }
      end

      def parse(text)
        ::Fhirpath::Parser.parse(text.to_s)
      rescue ::Fhirpath::Error
        {}
      end

      def walk(node, criteria)
        return unless node.is_a?(Hash)
        return walk_function(Syntax.children(node).first, criteria) if node['type'] == 'FunctionInvocation'

        note(node, criteria)
        criteria &&= !from_variable?(node) if CHAINS.include?(node['type'])
        Syntax.children(node).each { |child| walk(child, criteria) }
      end

      def note(node, criteria)
        case node['type']
        when 'MemberInvocation' then (criteria ? @criteria : @values) << Syntax.identifier(Syntax.children(node).first)
        when 'ExternalConstant' then @references << Syntax.constant_name(node)
        end
      end

      def walk_function(function, criteria)
        name, params = Syntax.children(function)
        Syntax.children(params || {}).each { |param| walk(param, criteria || CRITERIA.include?(Syntax.identifier(name))) }
      end

      # A chain from a variable inside a criterion, like `%patient.birthDate`, reads a value to compare with.
      def from_variable?(node)
        node = Syntax.children(node).first while CHAINS.include?(node&.dig('type'))
        node&.dig('type') == 'TermExpression' && Syntax.children(node).first&.dig('type') == 'ExternalConstantTerm'
      end
    end
  end
end
