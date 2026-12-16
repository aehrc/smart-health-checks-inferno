# frozen_string_literal: true

require 'fhir_models'
require 'uri'

module SmartHealthChecksTestKit
  # A questionnaire's x-fhir-query, used to pick the fetched resources the form would have received.
  class FormQuery
    attr_reader :resource_type

    def initialize(text)
      path, search = text.split('?', 2)
      @resource_type = path.split('/').last
      @criteria = search.to_s.split('&').filter_map { |pair| criterion(pair) }
      unknown = @criteria.map(&:first).reject { |name| element?(name) }
      raise ArgumentError, "#{text}: no #{resource_type} element for #{unknown.join(', ')}" if unknown.any?
    end

    def matches?(resource)
      resource['resourceType'] == resource_type &&
        @criteria.all? { |name, values| tokens(resource[name]).intersect?(values) }
    end

    private

    # Result parameters and values filled in at run time, like {{%patient.id}}, do not narrow the group's results.
    def criterion(pair)
      name, value = pair.split('=', 2).map(&:to_s)
      return if name.start_with?('_') || value.include?('{{')

      [URI.decode_uri_component(name), value.split(',').map { |token| URI.decode_uri_component(token) }]
    end

    def element?(name)
      FHIR.const_get(resource_type)::METADATA.key?(name)
    end

    # Every token search value the element answers to: code, system|code, |code, and canonical url.
    def tokens(element)
      [element].flatten.compact.flat_map do |value|
        next [value, value.split('|').first] if value.is_a?(String)

        codings = value['coding'] || [value]
        codings.flat_map { |coding| [coding['code'], "#{coding['system']}|#{coding['code']}"] }
      end
    end
  end
end
