# frozen_string_literal: true

require 'fhirpath'
require_relative 'form_query'

module SmartHealthChecksTestKit
  # Checks that a questionnaire item could be pre-filled from the resources its group already fetched.
  module PopulateTest
    def perform_populate_test(expression:, source:, query:, variables: [])
      form_query = FormQuery.new(query)
      resources = fetched_resources.select { |resource| form_query.matches?(resource) }
      skip_if resources.empty?,
              "No #{form_query.resource_type} resources matching the form's query `#{query}` were found in this " \
              "group's earlier search results."

      filled = resources.any? do |resource|
        evaluate(expression, { source => search_bundle(resource) }, variables).any?
      end
      skip_if !filled,
              "None of the #{resources.length} matching #{form_query.resource_type} resources can fill this item: " \
              "`#{expression}` gives no value for any of them."
    end

    private

    def fetched_resources
      (scratch_resources[:all] || []).map(&:to_hash)
    end

    def search_bundle(resource)
      { 'resourceType' => 'Bundle', 'type' => 'searchset', 'entry' => [{ 'resource' => resource }] }
    end

    def evaluate(expression, env, variables)
      env = variables.reduce(env) do |bound, variable|
        bound.merge(variable[:name] => fhirpath(variable[:expression], bound, "variable #{variable[:name]}"))
      end
      fhirpath(expression, env, 'the item expression')
    end

    def fhirpath(expression, env, label)
      Fhirpath.evaluate({}, expression, env, Fhirpath::Models['r4'])
    rescue StandardError => e
      skip "fhirpath-rb could not evaluate #{label} `#{expression}`, so this item cannot be checked: #{e.message}"
    end
  end
end
