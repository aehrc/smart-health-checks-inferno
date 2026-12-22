# frozen_string_literal: true

require_relative 'questionnaire_ids'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # Stops the generation when QUESTIONNAIRE_IDS lists something no separate set of tests can be generated for.
    class ListCheck
      # Extensions the SDC $assemble operation resolves, so only a form it has not run on has them.
      UNASSEMBLED_URLS = %w[subQuestionnaire assembleContext].map do |name|
        "http://hl7.org/fhir/uv/sdc/StructureDefinition/sdc-questionnaire-#{name}"
      end.freeze

      def initialize(ig_resources)
        @forms = ig_resources.get_resources_by_type('Questionnaire').to_h { |form| [form.id, form] }
      end

      def run
        check_ids
        check_assembled
        check_urls
      end

      private

      def check_ids
        raise 'QUESTIONNAIRE_IDS is empty: list at least one Questionnaire ID' if QUESTIONNAIRE_IDS.empty?

        repeated = QUESTIONNAIRE_IDS.tally.select { |_id, count| count > 1 }.keys
        raise "QUESTIONNAIRE_IDS repeats #{repeated.join(', ')}" if repeated.any?

        missing = QUESTIONNAIRE_IDS - @forms.keys
        raise "The IG package holds no Questionnaire with the listed ID #{missing.join(', ')}" if missing.any?
      end

      def check_assembled
        unassembled = QUESTIONNAIRE_IDS.find { |id| extension_urls(@forms[id]).intersect?(UNASSEMBLED_URLS) }
        raise "Questionnaire #{unassembled} must be assembled first: list the assembled form instead" if unassembled
      end

      def check_urls
        QUESTIONNAIRE_IDS.group_by { |id| @forms[id].url }.each do |url, ids|
          raise "Listed Questionnaires #{ids.join(', ')} share the canonical URL #{url}" if url && ids.size > 1
        end
      end

      def extension_urls(node)
        node.extension.map(&:url) + node.item.flat_map { |item| extension_urls(item) }
      end
    end
  end
end
