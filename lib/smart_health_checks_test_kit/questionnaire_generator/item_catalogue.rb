# frozen_string_literal: true

require 'inferno_suite_generator'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The questionnaire items the SHC suite gets a test for, built at generation time from the IG's questionnaires.
    class ItemCatalogue
      # `groups` are the suite groups the item reads from, in suite order. The test goes in the last of them.
      Item = Data.define(:link_id, :text, :groups) do
        def group = groups.last
        def earlier_group = groups[-2]
      end

      def initialize(ig_resources:, groups:)
        @groups = groups
        @sources = InfernoSuiteGenerator::QuestionnaireUsage.sources(ig_resources:, groups:)
      end

      def items
        titled_uses.group_by { |_source, use| use.link_id }.map do |link_id, pairs|
          Item.new(link_id:, text: pairs.first.last.text, groups: item_groups(link_id, pairs.map(&:first)))
        end
      end

      private

      def titled_uses
        @sources.flat_map { |source| source.item_uses.map { |use| [source, use] } }
                .select { |_source, use| use.text.to_s.match?(/\S/) }
      end

      def item_groups(link_id, sources)
        groups = sources.flat_map(&:groups).uniq.sort_by { |group| @groups.index(group) }
        raise "Questionnaire item #{link_id} reads from #{groups.size} groups: #{groups.map(&:title).join(', ')}" if groups.size > 2

        groups
      end
    end
  end
end
