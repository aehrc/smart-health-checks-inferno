# frozen_string_literal: true

require 'fhir_models'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The element of a group's profile that a path the form reads names, with its FHIR types. The path is cut at
    # the first element that holds a whole value, such as a CodeableConcept, and at an extension.
    class ProfileElements
      Element = Data.define(:path, :name, :types)

      WHOLE_VALUE_TYPES = %w[HumanName ContactPoint CodeableConcept Coding Quantity Reference].freeze
      # Extensions defined in packages the generator does not load (AU Base, HL7 extensions), by slice name.
      EXTENSION_TYPES = {
        'indigenousStatus' => 'Coding',
        'closingTheGapRegistration' => 'boolean',
        'noFixedAddress' => 'boolean',
        'individualPronouns' => 'CodeableConcept',
        'genderIdentity' => 'CodeableConcept',
        'recordedSexOrGender' => 'CodeableConcept'
      }.freeze
      EXTENSION_STEP = /\Aextension\[url=(?<url>.+)\]\z/

      # Extension URLs hold dots, so a step runs to the next dot outside brackets.
      def self.steps(path)
        path.scan(/(?:\[[^\]]*\]|[^.\[])+/)
      end

      def initialize(ig_resources, extension_types: EXTENSION_TYPES)
        @ig_resources = ig_resources
        @extension_types = extension_types
        @used_extension_types = Set.new
      end

      def unused_extension_types
        @extension_types.keys - @used_extension_types.to_a
      end

      # nil for a contained resource, which holds no value of the item.
      def element(group, path)
        steps = self.class.steps(path)
        definition = Definition.new(profile(group), group.resource)
        steps.each_with_index do |step, index|
          prefix = steps[..index].join('.')
          url = step[EXTENSION_STEP, :url]
          return extension(definition, prefix, url) if url

          definition = definition.fetch(step)
          return value_element(prefix, definition) if whole_value?(definition) || prefix == path
        end
      end

      private

      def profile(group)
        @ig_resources.profile_by_url(group.profile_url) || raise("No profile #{group.profile_url} in the IG package")
      end

      def whole_value?(definition)
        definition.types.intersect?(WHOLE_VALUE_TYPES)
      end

      def value_element(path, definition)
        Element.new(path:, name: path, types: definition.types) unless definition.types == ['Resource']
      end

      def extension(definition, path, url)
        name = definition.extension_slice(url) || raise("Extension #{url} has no slice in the profile")
        Element.new(path:, name:, types: extension_types(url, name))
      end

      def extension_types(url, name)
        definition = @ig_resources.profile_by_url(url)
        return Definition.new(definition, 'Extension').child('value').types if definition

        @used_extension_types << name
        [@extension_types.fetch(name) { raise "Extension #{url} is in neither the IG package nor the extension type table" }]
      end

      # One element definition in a profile, or in a base FHIR type once the profile does not list the element.
      class Definition
        def initialize(structure, id, element = nil)
          @structure = structure
          @id = id
          @element = element
        end

        def types
          slices = elements.select { |element| element.path == @element.path && element.id.start_with?("#{@id}:") }
          (@id.end_with?('[x]') && slices.any? ? slices : [@element]).flat_map { |element| element.type.map(&:code) }.uniq
        end

        def fetch(step)
          child(step) || raise("No element #{@id}.#{step} in #{@structure.url}")
        end

        def child(step)
          ["#{@id}.#{step}", "#{@id}.#{step}[x]"].each do |id|
            element = elements.find { |candidate| candidate.id == id }
            return Definition.new(@structure, id, element) if element
          end
          base_type&.child(step)
        end

        def extension_slice(url)
          elements.find do |element|
            element.path == "#{@element&.path || @id}.extension" && element.type.any? { |type| type.profile.to_a.include?(url) }
          end&.sliceName
        end

        private

        def elements
          @structure.snapshot.element
        end

        def base_type
          codes = @element&.type&.map(&:code).to_a
          return unless codes.one? && @structure.type != codes.first

          Definition.new(FHIR::Definitions.type_definition(codes.first), codes.first)
        end
      end
    end
  end
end
