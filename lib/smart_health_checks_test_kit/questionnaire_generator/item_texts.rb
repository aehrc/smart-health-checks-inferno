# frozen_string_literal: true

require 'yaml'
require_relative 'item_description'
require_relative 'item_overrides'
require_relative 'profile_elements'
require_relative 'title_elements'

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The title and description of each questionnaire item test.
    class ItemTexts
      include ItemOverrides

      Text = Data.define(:item, :label, :title, :description)
      NAMES_FILE = File.join(__dir__, 'test_names.yml')

      VERBS = { populate: 'Can populate %s in %s', calculate: 'Can use %s to calculate %s', show: 'Can use %s to show %s',
                create: 'Can create %s from %s', update: 'Can update %s from %s' }.freeze

      def initialize(items:, ig_resources:, labels: LABELS, names: YAML.load_file(NAMES_FILE),
                     extension_types: ProfileElements::EXTENSION_TYPES)
        @items = items
        @labels = labels
        @names = names.values.reduce({}, :merge)
        @listed_groups = names.flat_map { |group, listed| listed.keys.map { |link_id| [link_id, group] } }.to_h
        @profile_elements = ProfileElements.new(ig_resources, extension_types:)
      end

      def texts
        check_link_ids
        texts = @items.map { |item| text(item) }
        check_names(texts)
        check_groups
        unused = @profile_elements.unused_extension_types
        raise "Extension type table rows no form reads: #{unused.join(', ')}" if unused.any?

        texts
      end

      private

      def check_link_ids
        known = @items.filter_map(&:override_id)
        listed = [@labels, ELEMENTS, PRESENCE_ONLY, NOTES, SAMPLE_ANSWERS, PAIRED_QUERIES, @names].flat_map(&:keys)
        missing = (listed + OPTIONAL).uniq - known
        raise "Questionnaire test names and overrides list items the health check does not have: #{missing.join(', ')}" if missing.any?
      end

      def check_names(texts)
        differences = texts.filter_map do |text|
          listed = @names[text.item.override_id]
          "#{text.item.link_id}: #{text.title.inspect}, listed as #{listed.inspect}" if listed && listed != text.title
        end
        raise "Questionnaire test titles differ from #{NAMES_FILE}:\n#{differences.join("\n")}" if differences.any?
      end

      def check_groups
        moved = @items.filter_map do |item|
          listed = @listed_groups[item.override_id]
          "#{item.link_id}: in the #{item.group.title} group, listed under #{listed}" if listed && listed != item.group.title
        end
        raise "Questionnaire items are in other groups than #{NAMES_FILE} lists:\n#{moved.join("\n")}" if moved.any?
      end

      def text(item)
        label = @labels.fetch(item.override_id, item.label)
        notes = [*NOTES[item.override_id], PRESENCE_ONLY.dig(item.override_id, :note)].compact
        description = ItemDescription.new(item, label, notes:).to_s
        Text.new(item:, label:, title: title(item, label), description:)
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
        own = PRESENCE_ONLY.dig(item.override_id, :elements) || ELEMENTS[item.override_id]
        own ? groups.merge(item.group => own.map { |path| @profile_elements.element(item.group, path) }) : groups
      end

      def short_title(group)
        group.title.delete_prefix("#{group.resource} ")
      end
    end
  end
end
