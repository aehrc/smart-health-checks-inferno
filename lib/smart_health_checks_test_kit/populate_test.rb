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
      resources.each do |resource|
        value = evaluate(expression, { source => bound_data(resource, query) }, variables)
        pass "`#{expression}` gives #{shown(value)} for #{label(resource)}." unless value.empty?
      end
      skip unfilled_message(resources, expression)
    end

    # For items the form shows only where their expression is true; `false` hides them, unlike a populate item's `false`.
    # Takes the arguments of `perform_populate_test`.
    def perform_show_test(expression:, source:, query: nil, type: nil, variables: [])
      resources = matching_resources(query, type)
      resources.each do |resource|
        value = evaluate(expression, { source => bound_data(resource, query) }, variables)
        pass "The form's condition `#{expression}` is true for #{label(resource)}." if value == [true]
      end
      skip unshown_message(resources, expression)
    end

    # For items whose expression fhirpath-rb cannot evaluate. `elements` are FHIRPath paths from the resource.
    def perform_presence_test(elements:, query: nil, type: nil)
      resources = matching_resources(query, type)
      resources.each do |resource|
        found = elements.map { |path| [path, fhirpath(path, {}, "element #{path}", resource)] }
        pass "#{label(resource)} has #{shown_elements(found)}." if found.none? { |_path, value| value.empty? }
      end
      skip "None of the #{resources.length} matching #{resources.first['resourceType']} resources " \
           "has all of #{elements.map { |path| "`#{path}`" }.join(', ')}."
    end

    # Pairs each resource of this group with each resource that an earlier group saved in this run. `own` and `earlier`
    # take `source` with `query` or `type` as above; `earlier` also takes that group's `scratch_key` and `group` title.
    # `answers` are typed answers by linkId, such as `{ 'obs-weight-newresult' => { 'valueDecimal' => 70 } }`.
    def perform_paired_populate_test(expression:, own:, earlier:, variables: [], answers: {})
      saved = saved_matches(earlier)
      pairs = same_patient_pairs(own_matches(**own), saved, earlier[:group])
      context = questionnaire_response(answers)

      pairs.each do |pair|
        value = evaluate(expression, pair_bindings(pair, [own, earlier]), variables, context)
        pass "`#{expression}` gives #{shown(value)}." unless value.empty?
      end
      skip unfilled_pairs_message(pairs, expression)
    end

    private

    def matching_resources(query, type)
      form_query = FormQuery.new(query || type)
      resources = fetched_resources(form_query)
      skip_if resources.empty?, no_match_message(form_query.resource_type, query)
      resources
    end

    def own_matches(query: nil, type: nil, **)
      form_query = FormQuery.new(query || type)
      fetched_resources(form_query).tap do |resources|
        skip_if resources.empty?, no_match_message(form_query.resource_type, query)
      end
    end

    # A pair of two queries of the test's own group names the group's own scratch_key as the earlier one.
    def saved_matches(earlier)
      scratch_resources.equal?(scratch[earlier[:scratch_key]]) ? own_matches(**earlier) : earlier_matches(**earlier)
    end

    def earlier_matches(scratch_key:, group:, query: nil, type: nil, **)
      skip_if scratch.dig(scratch_key, :all).blank?, unsaved_message(group)
      form_query = FormQuery.new(query || type)
      saved_resources(scratch_key, form_query).tap do |resources|
        skip_if resources.empty?, no_match_message(form_query.resource_type, query, "the results of the #{group} group")
      end
    end

    def same_patient_pairs(owned, saved, group)
      owned.product(saved).select { |pair| same_patient?(pair) }.tap do |pairs|
        skip_if pairs.empty?, unpaired_message(owned, saved, group)
      end
    end

    def same_patient?(pair)
      references = pair.map { |resource| patient_reference(resource) }
      !references.include?(nil) && references.uniq.one?
    end

    def pair_bindings(pair, sources)
      sources.zip(pair).to_h { |source, resource| [source[:source], bound_data(resource, source[:query])] }
    end

    # An element with children is shown whole, as JSON.
    def shown(value)
      value.map { |part| part.is_a?(Hash) || part.is_a?(Array) ? "`#{part.to_json}`" : part.to_s }.join(', ')
    end

    def shown_elements(found)
      found.map { |path, value| "`#{path}`: #{shown(value)}" }.join(', ')
    end

    def label(resource)
      type = resource['resourceType']
      resource['id'] ? "#{type}/#{resource['id']}" : "#{type} (no id)"
    end

    def unfilled_message(resources, expression)
      "None of the #{resources.length} matching #{resources.first['resourceType']} resources can fill this item: " \
        "`#{expression}` gives no value for any of them."
    end

    def unshown_message(resources, expression)
      "None of the #{resources.length} matching #{resources.first['resourceType']} resources can show this item: " \
        "the form's condition `#{expression}` is not true for any of them."
    end

    def unfilled_pairs_message(pairs, expression)
      types = pairs.first.map { |resource| resource['resourceType'] }.join(' and ')
      "None of the #{pairs.length} #{types} pairs can fill this item: `#{expression}` gives no value for any of them."
    end

    def unsaved_message(group)
      "No results of the #{group} group were saved earlier in this test run, so this item cannot be checked. " \
        "Run the #{group} group before this one in the same test run, for example by running the whole suite."
    end

    def unpaired_message(owned, saved, group)
      "None of the #{owned.length} #{owned.first['resourceType']} resources shares a patient with the " \
        "#{saved.length} #{saved.first['resourceType']} resources saved by the #{group} group."
    end

    def patient_reference(resource)
      return "Patient/#{resource['id']}" if resource['resourceType'] == 'Patient'

      resource.dig('subject', 'reference').to_s[%r{Patient/[^/]+\z}]
    end

    def no_match_message(resource_type, query, results = "this group's earlier search results")
      matching = query ? " matching the form's query `#{query}`" : ''
      "No #{resource_type} resources#{matching} were found in #{results}."
    end

    def fetched_resources(form_query)
      (scratch_resources[:all] || []).map(&:to_hash).select { |resource| form_query.matches?(resource) }
    end

    def saved_resources(scratch_key, form_query)
      (scratch.dig(scratch_key, :all) || []).map(&:to_hash).select { |resource| form_query.matches?(resource) }
    end

    def questionnaire_response(answers)
      items = answers.map { |link_id, answer| { 'linkId' => link_id, 'answer' => [answer] } }
      { 'resourceType' => 'QuestionnaireResponse', 'item' => items }
    end

    # A query variable holds the search Bundle the form would receive; a launch context holds the resource itself.
    def bound_data(resource, query)
      return resource unless query

      { 'resourceType' => 'Bundle', 'type' => 'searchset', 'entry' => [{ 'resource' => resource }] }
    end

    def evaluate(expression, env, variables, context = {})
      definitions = variables.to_h { |variable| variable.values_at(:name, :expression) }
      fhirpath(expression, bind_reads(expression, env, definitions, context), 'the item expression', context)
    end

    # Evaluating only what the expression reads keeps a form variable fhirpath-rb cannot handle from failing unrelated items.
    def bind_reads(expression, env, definitions, context)
      references(expression).reduce(env) do |bound, name|
        next bound if bound.key?(name) || !definitions.key?(name)

        bound = bind_reads(definitions[name], bound, definitions, context)
        bound.merge(name => fhirpath(definitions[name], bound, "variable #{name}", context))
      end
    end

    def references(expression)
      expression.gsub(/'(?:[^'\\]|\\.)*'/, '').scan(/%(?:`([^`]+)`|(\w+))/).map { |names| names.compact.first }.uniq
    end

    def fhirpath(expression, env, label, context)
      Fhirpath.evaluate(context, expression, env, Fhirpath::Models['r4'])
    rescue StandardError => e
      skip "fhirpath-rb could not evaluate #{label} `#{expression}`, so this item cannot be checked: #{e.message}"
    end
  end
end
