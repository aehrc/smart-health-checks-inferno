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
      definitions = variables.to_h { |variable| variable.values_at(:name, :expression) }
      fhirpath(expression, bind_reads(expression, env, definitions), 'the item expression')
    end

    # Evaluating only what the expression reads keeps a form variable fhirpath-rb cannot handle from failing unrelated items.
    def bind_reads(expression, env, definitions)
      references(expression).reduce(env) do |bound, name|
        next bound if bound.key?(name) || !definitions.key?(name)

        bound = bind_reads(definitions[name], bound, definitions)
        bound.merge(name => fhirpath(definitions[name], bound, "variable #{name}"))
      end
    end

    def references(expression)
      expression.gsub(/'(?:[^'\\]|\\.)*'/, '').scan(/%(?:`([^`]+)`|(\w+))/).map { |names| names.compact.first }.uniq
    end

    def fhirpath(expression, env, label)
      Fhirpath.evaluate({}, expression, env, Fhirpath::Models['r4'])
    rescue StandardError => e
      skip "fhirpath-rb could not evaluate #{label} `#{expression}`, so this item cannot be checked: #{e.message}"
    end
  end
end
