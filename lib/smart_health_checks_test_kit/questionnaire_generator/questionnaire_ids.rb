# frozen_string_literal: true

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The form that the hand-kept test names and ItemOverrides belong to, and whose test ids hold no form ID.
    HEALTH_CHECK_ID = 'AboriginalTorresStraitIslanderHealthCheck'
    # The resource IDs of the IG's Questionnaires to generate tests for. By ID, as Questionnaires can share a URL.
    QUESTIONNAIRE_IDS = %w[AboriginalTorresStraitIslanderHealthCheck].freeze

    # The list for the suite being generated: `configs.generic.questionnaire_ids` of its config, else QUESTIONNAIRE_IDS.
    def self.questionnaire_ids
      Registry.get(:config_keeper)&.get('configs.generic.questionnaire_ids') || QUESTIONNAIRE_IDS
    end

    # The id of the sub-group that holds a form's item tests when the suite covers several forms.
    def self.form_sub_group_id(questionnaire_id) = "form_items_#{questionnaire_id.underscore.tr('.', '_')}"
  end
end
