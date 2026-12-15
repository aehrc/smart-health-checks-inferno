# frozen_string_literal: true

require 'inferno_suite_generator'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # A questionnaire's items by linkId, each with its ancestors from the outermost.
    class FormItems
      def initialize(form)
        @items = descendants(form.root, [])
      end

      def size
        @items.size
      end

      def group?(link_id)
        node(link_id)['type'] == 'group'
      end

      def titled_ancestors(link_id)
        @items.fetch(link_id).last.filter_map { |ancestor| ancestor['text'] }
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

      def descendants(node, ancestors)
        list(node['item']).each_with_object({}) do |child, found|
          found[child['linkId']] = [child, ancestors]
          found.merge!(descendants(child, ancestors + [child]))
        end
      end

      def list(value)
        InfernoSuiteGenerator::QuestionnaireUsage::Form.list(value)
      end
    end
  end
end
