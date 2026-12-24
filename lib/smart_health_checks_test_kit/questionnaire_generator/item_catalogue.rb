# frozen_string_literal: true

require 'inferno_suite_generator'
require_relative '../form_query'
require_relative 'form_items'
require_relative 'lab_matcher'
require_relative 'questionnaire_ids'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The questionnaire items the SHC suite gets a test for, built at generation time from the IG's questionnaires
    # that QUESTIONNAIRE_IDS lists.
    class ItemCatalogue
      # What an item reads from, or writes to, in one group. `source` names the form's query variable, launch context
      # or extraction template; `query` is the x-fhir-query text of a query variable.
      Binding = Data.define(:group, :source, :query, :elements)

      # `bindings` are in suite order, and the test goes in the group of the last one. `variables` are the FHIRPath
      # variables in scope, outermost first.
      Item = Data.define(:form, :link_id, :text, :label, :ancestors, :kind, :extension, :expression, :variables,
                         :bindings) do
        def groups = bindings.map(&:group).uniq
        def group = groups.last
        def earlier_group = groups[-2]
        def health_check? = form.root['id'] == HEALTH_CHECK_ID

        # The key of the item's hand-kept entries. Only the health check has any, even where forms share a linkId.
        def override_id = (link_id if health_check?)
      end

      KINDS = { 'initialExpression' => :populate, 'calculatedExpression' => :populate, 'enableWhenExpression' => :show }.freeze
      # Health check items whose answer the form computes from several values, like a BMI or a ratio, rather than takes from
      # one: their expressions are initial or calculated ones like any other.
      CALCULATED = %w[obs-bmi-lastresult obs-bmi-newresult cvdrisk-totalhdlratio].freeze
      TEMPLATE = 'templateExtract'

      def initialize(ig_resources:, groups:)
        @groups = groups
        @listed_ids = QuestionnaireGenerator.questionnaire_ids
        sources = InfernoSuiteGenerator::QuestionnaireUsage.sources(ig_resources:, groups:)
                                                           .select { |source| @listed_ids.include?(source.form.root['id']) }
        @sources = sources + lab_sources(ig_resources, sources)
        @forms = {}
      end

      def items
        items = tested_uses.group_by { |source, use| [source.form, use.link_id] }
                           .map { |(_form, link_id), pairs| item(link_id, pairs) }
        untested = @listed_ids - items.map { |item| item.form.root['id'] }
        raise "Questionnaire #{untested.join(', ')} gives no form item test" if untested.any?

        items
      end

      private

      def lab_sources(ig_resources, sources)
        matcher = LabMatcher.new(@groups)
        sources.map(&:form).uniq.flat_map do |form|
          InfernoSuiteGenerator::QuestionnaireUsage::Query.in(form, matcher, ig_resources)
        end
      end

      def tested_uses
        @sources.flat_map { |source| source.item_uses.map { |use| [source, use] } }
                .select { |source, use| use.text.to_s.match?(/\S/) && !container_use?(source, use) }
      end

      # A group's population context and visibility only serve the items inside it, which get their own entries.
      def container_use?(source, use)
        use.extension != TEMPLATE && form_items(source.form).group?(use.link_id)
      end

      def item(link_id, pairs)
        source, use = pairs.first
        form_items = form_items(source.form)
        Item.new(form: source.form, link_id:, text: use.text, label: form_items.label(link_id),
                 ancestors: form_items.titled_ancestors(link_id), kind: item_kind(link_id, pairs),
                 extension: use.extension, expression: form_items.expression(link_id, use.extension),
                 variables: form_items.variables(link_id), bindings: bindings(link_id, pairs))
      end

      def item_name(source, link_id) = "Questionnaire #{source.form.root['id']} item #{link_id}"

      def form_items(form)
        @forms[form] ||= FormItems.new(form)
      end

      def item_kind(link_id, pairs)
        ways = pairs.map { |source, use| [use.extension, use_kind(link_id, source, use)] }.uniq
        raise "#{item_name(pairs.first.first, link_id)} is used in several ways: #{ways.map(&:first).join(', ')}" unless ways.one?

        ways.first.last
      end

      def use_kind(link_id, source, use)
        return template_kind(source) if use.extension == TEMPLATE
        return :calculate if source.form.root['id'] == HEALTH_CHECK_ID && CALCULATED.include?(link_id)

        KINDS.fetch(use.extension) { raise "#{item_name(source, link_id)}: no test kind for its #{use.extension}" }
      end

      def template_kind(source)
        patch = source.lookups(nil).any? { |request, _options| request == 'patch' }
        patch ? :update : :create
      end

      def bindings(link_id, pairs)
        bindings = pairs.group_by(&:first).map { |source, uses| item_binding(link_id, source, uses.map(&:last)) }
        at_most_two_groups(item_name(pairs.first.first, link_id), bindings.map(&:group).uniq)
        bindings.sort_by { |binding| @groups.index(binding.group) }
      end

      def at_most_two_groups(name, groups)
        raise "#{name} reads from #{groups.size} groups: #{groups.map(&:title).join(', ')}" if groups.size > 2
      end

      def item_binding(link_id, source, uses)
        name = item_name(source, link_id)
        group = only_group(name, source)
        binding = Binding.new(group:, source: source.name, query: source.query&.to_s, elements: elements(group, uses))
        check_readable(name, binding) unless uses.first.extension == TEMPLATE
        binding
      end

      def only_group(name, source)
        raise "#{name}: #{source.name} links to #{source.groups.size} groups" unless source.groups.one?

        source.groups.first
      end

      # The populate tests pick resources with FormQuery and look for these elements; an item they cannot check
      # would raise at run time or pass on no element.
      def check_readable(name, binding)
        FormQuery.new(binding.query || binding.group.resource)
        raise "#{name} reads no element of #{binding.source}" if binding.elements.empty?
      rescue ArgumentError => e
        raise ArgumentError, "#{name}: #{e.message}"
      end

      def elements(group, uses)
        elements = uses.flat_map(&:reads).uniq
        group.resource == 'Observation' ? elements - ['status'] : elements
      end
    end
  end
end
