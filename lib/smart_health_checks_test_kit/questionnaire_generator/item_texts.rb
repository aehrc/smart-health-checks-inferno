# frozen_string_literal: true

require 'yaml'
require_relative 'item_description'
require_relative 'profile_elements'
require_relative 'title_elements'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The title and description of each questionnaire item test.
    class ItemTexts
      Text = Data.define(:item, :title, :description)
      NAMES_FILE = File.join(__dir__, 'test_names.yml')

      # Labels of the agreed test names that the label rule does not give.
      LABELS = {
        'obs-bmi-newresult' => 'BMI > New result',
        'obs-bmi-lastresult' => 'BMI > Last result value',
        'cvdrisk-bmi-height-decimal' => 'CVD risk > Height',
        'cvdrisk-bmi-weight-decimal' => 'CVD risk > Weight',
        '818ce640-c8dd-457d-b607-3aaa8da38524' => 'CVD risk > Systolic blood pressure',
        '333007c7-47a9-482b-af11-e55484abf2ae' => 'CVD risk > Smoking status',
        'bp-newbp-systolic' => 'Blood pressure > New result',
        'bp-lastbp-systolic' => 'Blood pressure > Last result value systolic',
        'bp-lastbp-diastolic' => 'Blood pressure > Last result value diastolic',
        '99932a93-8135-47b2-933b-fd751b34b7af' => 'Cholesterol > Total Cholesterol',
        'c14b4513-1e20-461d-97f4-4631711adc65' => 'Cholesterol > HDL Cholesterol',
        'cvdrisk-totalhdlratio' => 'Cholesterol > Ratio of total cholesterol to HDL cholesterol',
        'cvdrisk-hba1c-mmol-decimal' => 'Additional diabetes details > Glycated haemoglobin (HbA1c)',
        'cvdrisk-uacr-decimal' => 'Additional diabetes details > uACR',
        'cvdrisk-egfr-decimal' => 'Additional diabetes details > eGFR'
      }.freeze

      # Elements of the item's own group that the agreed test names give and the element rule does not: profile
      # slices the form picks by code, and dates the form only filters by.
      ELEMENTS = {
        'bp-lastbp-systolic' => ['component:SystolicBP.value'],
        'bp-lastbp-diastolic' => ['component:DiastolicBP.value'],
        '818ce640-c8dd-457d-b607-3aaa8da38524' => ['component:SystolicBP.value', 'effective'],
        'cvdrisk-bmi-weight-decimal' => %w[value effective],
        'cvdrisk-bmi-height-decimal' => %w[value effective]
      }.freeze

      # Items whose expression fhirpath-rb cannot evaluate, so their tests check only that these elements are present.
      PRESENCE_ONLY = {
        'history-atrial-fibrillation-boolean' => ['code'],
        '1c1eea28-6c82-4b7b-aaa3-8655ce70f2fd' => ['code'],
        'cvdrisk-diabetes-years-integer' => %w[onset code],
        '56ef44bb-3d1d-4972-aad1-834b69185d61' => ['extension[url=http://hl7.org/fhir/StructureDefinition/individual-recordedSexOrGender]']
      }.freeze

      # Description notes the agreed run-time behaviour needs.
      NOTES = {
        'obs-bmi-newresult' => ['The weight typed into the form is a sample of 70 kg; the height comes from the server.']
      }.freeze

      VERBS = { populate: 'Can populate %s in %s', calculate: 'Can use %s to calculate %s', show: 'Can use %s to show %s',
                create: 'Can create %s from %s', update: 'Can update %s from %s' }.freeze

      def initialize(items:, ig_resources:, labels: LABELS, names: YAML.load_file(NAMES_FILE),
                     extension_types: ProfileElements::EXTENSION_TYPES)
        @items = items
        @labels = labels
        @names = names.values.reduce({}, :merge)
        @profile_elements = ProfileElements.new(ig_resources, extension_types:)
      end

      def texts
        check_link_ids
        texts = @items.map { |item| text(item) }
        check_names(texts)
        unused = @profile_elements.unused_extension_types
        raise "Extension type table rows no form reads: #{unused.join(', ')}" if unused.any?

        texts
      end

      private

      def check_link_ids
        known = @items.map(&:link_id)
        missing = [@labels, ELEMENTS, PRESENCE_ONLY, NOTES, @names].flat_map(&:keys).uniq - known
        raise "Questionnaire test names and overrides list items no form has: #{missing.join(', ')}" if missing.any?
      end

      def check_names(texts)
        differences = texts.filter_map do |text|
          listed = @names[text.item.link_id]
          "#{text.item.link_id}: #{text.title.inspect}, listed as #{listed.inspect}" if listed && listed != text.title
        end
        raise "Questionnaire test titles differ from #{NAMES_FILE}:\n#{differences.join("\n")}" if differences.any?
      end

      def text(item)
        label = @labels.fetch(item.link_id, item.label)
        description = ItemDescription.new(item, label, notes: NOTES.fetch(item.link_id, [])).to_s
        Text.new(item:, title: title(item, label), description:)
      end

      def title(item, label)
        subject = %i[create update].include?(item.kind) ? short_title(item.group) : elements_phrase(item)
        format(VERBS.fetch(item.kind), subject, label)
      end

      def elements_phrase(item)
        groups = elements_by_group(item)
        phrases = groups.flat_map do |group, elements|
          prefix = group_prefix(item, group, groups.keys)
          elements.map { |element| "#{prefix}#{element.name} (#{element.types.join(' or ')})" }
        end
        phrases.size > 1 ? "#{phrases[0..-2].join(', ')} and #{phrases.last}" : phrases.first
      end

      # Two groups of one resource type are told apart by group, and of two types the earlier one by type.
      def group_prefix(item, group, groups)
        return '' if groups.one?
        return "#{short_title(group)} " if groups.map(&:resource).uniq.one?

        group == item.group ? '' : "#{group.resource}."
      end

      def elements_by_group(item)
        groups = TitleElements.new(item, @profile_elements).by_group
        own = PRESENCE_ONLY[item.link_id] || ELEMENTS[item.link_id]
        own ? groups.merge(item.group => own.map { |path| @profile_elements.element(item.group, path) }) : groups
      end

      def short_title(group)
        group.title.delete_prefix("#{group.resource} ")
      end
    end
  end
end
