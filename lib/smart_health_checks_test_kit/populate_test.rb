# frozen_string_literal: true

require 'fhirpath'
require_relative 'form_query'

module SmartHealthChecksTestKit
  # Checks that a questionnaire item could be pre-filled from the resources its group already fetched.
  module PopulateTest
    # `source` names what the form binds the data to: an x-fhir-query variable with its `query`, or a launch
    # context with its resource `type`. `variables` are the form's FHIRPath variables in scope, outermost first.
    def perform_populate_test(expression:, source:, query: nil, type: nil, variables: [])
      resources = matching_resources(query, type)
      filled = resources.any? do |resource|
        !evaluate(expression, { source => bound_data(resource, query) }, variables).empty?
      end
      skip_if !filled, unfilled_message(resources, expression)
    end

    # For items whose expression fhirpath-rb cannot evaluate. `elements` are FHIRPath paths from the resource.
    def perform_presence_test(elements:, query: nil, type: nil)
      resources = matching_resources(query, type)
      filled = resources.any? do |resource|
        elements.all? { |path| !fhirpath(path, {}, "element #{path}", resource:).empty? }
      end
      skip_if !filled, "None of the #{resources.length} matching #{resources.first['resourceType']} resources " \
                       "has all of #{elements.map { |path| "`#{path}`" }.join(', ')}."
    end

    private

    def matching_resources(query, type)
      form_query = FormQuery.new(query || type)
      resources = fetched_resources(form_query)
      skip_if resources.empty?, no_match_message(form_query.resource_type, query)
      resources
    end

    def unfilled_message(resources, expression)
      "None of the #{resources.length} matching #{resources.first['resourceType']} resources can fill this item: " \
        "`#{expression}` gives no value for any of them."
    end

    def no_match_message(resource_type, query)
      matching = query ? " matching the form's query `#{query}`" : ''
      "No #{resource_type} resources#{matching} were found in this group's earlier search results."
    end

    def fetched_resources(form_query)
      (scratch_resources[:all] || []).map(&:to_hash).select { |resource| form_query.matches?(resource) }
    end

    # A query variable holds the search Bundle the form would receive; a launch context holds the resource itself.
    def bound_data(resource, query)
      return resource unless query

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

    def fhirpath(expression, env, label, resource: {})
      Fhirpath.evaluate(resource, expression, env, Fhirpath::Models['r4'])
    rescue StandardError => e
      skip "fhirpath-rb could not evaluate #{label} `#{expression}`, so this item cannot be checked: #{e.message}"
    end
  end
end
