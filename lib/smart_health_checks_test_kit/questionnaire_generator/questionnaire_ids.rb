# frozen_string_literal: true

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The form that the hand-kept test names and ItemOverrides belong to, and whose test ids hold no form ID.
    HEALTH_CHECK_ID = 'AboriginalTorresStraitIslanderHealthCheck'
    # The resource IDs of the IG's Questionnaires to generate tests for. By ID, as Questionnaires can share a URL.
    QUESTIONNAIRE_IDS = %w[AboriginalTorresStraitIslanderHealthCheck].freeze
  end
end
