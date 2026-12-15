# frozen_string_literal: true

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Links the laboratory result queries of the forms to the Pathology Result group. No Observation profile fixes
    # their codes, so the questionnaire usage tracing links them to no group.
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
  end
end
