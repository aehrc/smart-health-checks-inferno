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

      # No Observation profile fixes the codes of the laboratory results the forms query, so the tracing links them
      # to no group.
      class LabMatcher
        PATHOLOGY_RESULT_PROFILE = 'https://smartforms.csiro.au/ig/StructureDefinition/SHCPathologyResult'
        LOINC = 'http://loinc.org'
        LAB_CODES = %w[14647-2 14646-4 32309-7 59261-8 32294-1 62238-1].freeze

        def initialize(groups)
          @groups = groups.select { |group| group.profile_url == PATHOLOGY_RESULT_PROFILE }
          raise "No suite group for #{PATHOLOGY_RESULT_PROFILE} to put the laboratory items in" if @groups.empty?
        end

        def match(resource_type, codes: {}, **)
          @groups if resource_type == 'Observation' && codes.fetch(:code, []).any? { |coding| lab?(coding) }
        end

        private

        def lab?(coding)
          [nil, LOINC].include?(coding[:system]) && LAB_CODES.include?(coding[:code])
        end
      end

      def initialize(ig_resources:, groups:)
        @groups = groups
        @sources = InfernoSuiteGenerator::QuestionnaireUsage.sources(ig_resources:, groups:)
        @sources += lab_sources(ig_resources)
      end

      def items
        titled_uses.group_by { |_source, use| use.link_id }.map do |link_id, pairs|
          Item.new(link_id:, text: pairs.first.last.text, groups: item_groups(link_id, pairs.map(&:first)))
        end
      end

      private

      def lab_sources(ig_resources)
        matcher = LabMatcher.new(@groups)
        @sources.map(&:form).uniq.flat_map do |form|
          InfernoSuiteGenerator::QuestionnaireUsage::Query.in(form, matcher, ig_resources)
        end
      end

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
