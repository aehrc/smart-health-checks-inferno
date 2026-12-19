# frozen_string_literal: true

require 'inferno_suite_generator'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # A questionnaire's items by linkId, each with its ancestors from the outermost.
    class FormItems
      Form = InfernoSuiteGenerator::QuestionnaireUsage::Form

      def initialize(form)
        @root = form.root
        @items = descendants(form.root, [])
        @text_counts = @items.values.filter_map { |node, _ancestors| node['text'] }.tally
      end

      def size
        @items.size
      end

      def group?(link_id)
        node(link_id)['type'] == 'group'
      end

      def titled_ancestors(link_id)
        ancestors(link_id).filter_map { |ancestor| ancestor['text'] }
      end

      # The item's text, after its nearest titled group where the text alone does not tell which item it is: the
      # text repeats in the form, or the group repeats once per resource or element. A top-level section is no prefix.
      def label(link_id)
        text = node(link_id)['text']
        titled = titled_ancestors(link_id)
        return text if titled.size < 2

        repeats = @text_counts[text] > 1 || ancestors(link_id).any? { |ancestor| population_context?(ancestor) }
        repeats ? "#{titled.last} > #{text}" : text
      end

      # The FHIRPath variables and population contexts the item's expressions can read, outermost first.
      def variables(link_id)
        [@root, *ancestors(link_id), node(link_id)].flat_map do |scope|
          list(scope['extension']).select { |extension| Form::NAMING_URLS.include?(extension['url']) }
                                  .map { |extension| extension['valueExpression'] }
                                  .select { |value| value['language'] == Form::FHIRPATH }
                                  .map { |value| { name: value['name'], expression: value['expression'] } }
        end
      end

      # `extension` is the SDC extension name without its prefix, such as `initialExpression`.
      def expression(link_id, extension)
        url_end = "sdc-questionnaire-#{extension}"
        found = list(node(link_id)['extension']).find { |candidate| candidate['url'].to_s.end_with?(url_end) }
        found&.dig('valueExpression', 'expression')
      end

      private

      def node(link_id)
        @items.fetch(link_id).first
      end

      def ancestors(link_id)
        @items.fetch(link_id).last
      end

      def population_context?(node)
        list(node['extension']).any? { |extension| extension['url'] == Form::POPULATION_CONTEXT_URL }
      end

      def descendants(node, ancestors)
        list(node['item']).each_with_object({}) do |child, found|
          found[child['linkId']] = [child, ancestors]
          found.merge!(descendants(child, ancestors + [child]))
        end
      end

      def list(value)
        Form.list(value)
      end
    end
  end
end
