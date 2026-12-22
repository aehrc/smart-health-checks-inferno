# frozen_string_literal: true

require 'erb'
require_relative 'item_overrides'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The Markdown description of one questionnaire item test.
    class ItemDescription
      ACTIONS = {
        populate: 'The form pre-fills it with this FHIRPath expression:',
        calculate: 'The form calculates it with this FHIRPath expression:',
        show: 'The form shows it when this FHIRPath expression is true:'
      }.freeze
      LATEST = 'The test checks each fetched result on its own, so it can pass on an older result where the form, ' \
               'which reads only the latest, would show nothing.'
      PAIRED_LATEST = 'The test checks pairs of results of one patient, each pair on its own, so it can pass on an ' \
                      'older result where the form, which reads only the latest, would show nothing.'
      SAMPLE = "The %s that test sends is a sample from %s, not the form's own output."
      KIT_DATA = "the test kit's data"
      PATCH_DATA = "#{KIT_DATA} or the Extra Transaction Bundle input".freeze

      FHIRPATH_LAB = 'https://fhirpath-lab.com/FhirPath'
      # The published assembled form: the IG package holds only its sections, as separate questionnaires.
      HOSTED_FORM = 'https://smartforms.csiro.au/api/fhir/Questionnaire/AboriginalTorresStraitIslanderHealthCheck'

      def initialize(item, label, notes: [])
        @item = item
        @label = label
        @notes = notes
      end

      def to_s
        section = ", in the #{@item.ancestors.first} section" if @item.ancestors.any?
        ["Form item **#{@label}**#{section}.", *body, '', link_id_line, '', *definition].join("\n")
      end

      private

      def link_id_line
        query = { expression: "repeat(item).where(linkId = '#{@item.link_id}')", resource: HOSTED_FORM }
                .map { |name, value| "#{name}=#{ERB::Util.url_encode(value)}" }.join('&')
        "linkId: [`#{@item.link_id}`](#{FHIRPATH_LAB}?#{query}) (opens the item in FHIRPath Lab)"
      end

      def definition
        ['**Where it is defined**',
         "- Questionnaire: #{@item.form.title} (`#{@item.form.url}`)",
         "- Path: #{path}",
         "- linkId: `#{@item.link_id}`",
         "- Defined by: the item's `#{@item.extension}` extension"]
      end

      # A group whose text is a sentence instructs the reader; it does not name a place in the form.
      def path
        [*@item.ancestors.reject { |text| text.end_with?('.') }, @item.text].join(' > ')
      end

      def body
        group = @item.group.title.delete_prefix("#{@item.group.resource} ")
        case @item.kind
        when :create
          ["The form creates #{group.match?(/\A[AEIOU]/) ? 'an' : 'a'} #{group} from its answers.", '',
           "This test repeats the result of this group's create test. #{format(SAMPLE, 'resource', KIT_DATA)}"]
        when :update
          ["The form updates the recorded #{group} from its answers with a FHIRPath Patch.", '',
           "This test repeats the result of this group's FHIRPath Patch test. #{format(SAMPLE, 'patch', PATCH_DATA)}"]
        else [ACTIONS.fetch(@item.kind), '', '```', @item.expression, '```', *reading_notes]
        end
      end

      def reading_notes
        notes = [(latest if @item.bindings.any? { |binding| binding.query.to_s.include?('_sort=') }), *@notes].compact
        notes.any? ? ['', *notes] : []
      end

      # Mirrors ItemCall, which pairs the results of the item's two groups or of its PAIRED_QUERIES.
      def latest
        @item.earlier_group || ItemOverrides::PAIRED_QUERIES.key?(@item.override_id) ? PAIRED_LATEST : LATEST
      end
    end
  end
end
