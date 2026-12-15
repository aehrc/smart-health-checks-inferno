# frozen_string_literal: true

require 'inferno_suite_generator'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The questionnaire items the SHC suite gets a test for, built at generation time from the IG's questionnaires.
    class ItemCatalogue
      Item = Data.define(:link_id, :text)

      def initialize(ig_resources:, groups:)
        @sources = InfernoSuiteGenerator::QuestionnaireUsage.sources(ig_resources:, groups:)
      end

      def items
        uses = @sources.flat_map { |source| source.item_uses.map { |use| [source, use] } }
                       .select { |_source, use| use.text.to_s.match?(/\S/) }
        uses.group_by { |_source, use| use.link_id }.map do |link_id, pairs|
          Item.new(link_id:, text: pairs.first.last.text)
        end
      end
    end
  end
end
