# frozen_string_literal: true

require 'fhirpath'
require_relative 'form_query'

module SmartHealthChecksTestKit
  # Checks that a questionnaire item could be pre-filled from the resources its group already fetched.
  module PopulateTest
    def perform_populate_test(expression:, source:, query:, variables: [])
      form_query = FormQuery.new(query)
      resources = (scratch_resources[:all] || []).map(&:to_hash).select { |resource| form_query.matches?(resource) }
      filled = resources.any? do |resource|
        evaluate(expression, { source => search_bundle(resource) }, variables).any?
      end
      skip 'None of the fetched resources can fill this item' unless filled
    end

    private

    def search_bundle(resource)
      { 'resourceType' => 'Bundle', 'type' => 'searchset', 'entry' => [{ 'resource' => resource }] }
    end

    def evaluate(expression, env, variables)
      env = variables.reduce(env) do |bound, variable|
        bound.merge(variable[:name] => Fhirpath.evaluate({}, variable[:expression], bound, Fhirpath::Models['r4']))
      end
      Fhirpath.evaluate({}, expression, env, Fhirpath::Models['r4'])
    end
  end
end
