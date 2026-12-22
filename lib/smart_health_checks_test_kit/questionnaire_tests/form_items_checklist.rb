# frozen_string_literal: true

require_relative '../questionnaire_generator/questionnaire_ids'

module SmartHealthChecksTestKit
  # A Markdown checklist of a suite's form item tests, one part per listed form, from their latest results in a session.
  class FormItemsChecklist
    # The words the generator starts each form item test's description with.
    DESCRIPTION = /^Form item \*\*(?<label>.+?)\*\*(?:, in the (?<section>.+) section)?\.$/
    WORKS = '✅'
    SKIPPED = '⏭️'
    FAILED = '❌'
    UNCHECKED = '⬜'
    MARKS = { 'pass' => WORKS, 'skip' => SKIPPED, 'fail' => FAILED, 'error' => FAILED }.freeze

    Item = Data.define(:label, :section, :number, :mark, :group)

    def initialize(suite, test_session_id)
      @tests = tests_in(suite).select { |test| test.id.to_s.include?('_form_item_') }
      @test_session_id = test_session_id
    end

    def empty?
      items.all? { |item| item.mark == UNCHECKED }
    end

    def to_s
      return [totals(items), legend, *tables(items)].join("\n\n") if QuestionnaireGenerator::QUESTIONNAIRE_IDS.one?

      parts = items_by_form.flat_map { |form_items| ["### #{form_items.first.group.title}", totals(form_items), *tables(form_items)] }
      [legend, *parts].join("\n\n")
    end

    private

    def items
      @items ||= @tests.map do |test|
        words = DESCRIPTION.match(test.description.to_s)
        Item.new(label: words ? words[:label] : test.title, section: (words && words[:section]) || 'Other',
                 number: test.short_id, mark: MARKS.fetch(latest_results[test.id.to_s], UNCHECKED), group: test.parent)
      end
    end

    def items_by_form
      in_list_order = QuestionnaireGenerator::QUESTIONNAIRE_IDS.map { |id| QuestionnaireGenerator.form_sub_group_id(id) }
      items.group_by { |item| item.group.id.to_s.split('-').last }
           .sort_by { |sub_group_id, _items| in_list_order.index(sub_group_id) || in_list_order.size }
           .map(&:last)
    end

    def tests_in(runnable)
      runnable.children.flat_map { |child| child < Inferno::Entities::Test ? [child] : tests_in(child) }
    end

    def latest_results
      @latest_results ||= Inferno::Repositories::Results.new
                                                        .current_results_for_test_session_and_runnables(@test_session_id, @tests)
                                                        .to_h { |result| [result.test_id.to_s, result.result] }
    end

    def totals(items)
      marks = items.map(&:mark).tally
      marks.default = 0
      "**#{marks[WORKS]} of #{items.size}** form items work with this server's data, " \
        "#{marks[SKIPPED]} skipped and #{marks[FAILED]} failed." \
        "#{" #{marks[UNCHECKED]} have no result yet." if marks[UNCHECKED].positive?}"
    end

    # The empty box appears only when some groups have not run in the session, so its legend does too.
    def legend
      marks = ["#{WORKS} works", "#{SKIPPED} skipped: no data to check the item", "#{FAILED} failed"]
      marks << "#{UNCHECKED} no result yet: its group has not run in this session" if items.any? { |item| item.mark == UNCHECKED }
      marks.join(' · ')
    end

    def tables(items)
      items.group_by(&:section).map { |section, listed| table(section, listed) }
    end

    def table(section, items)
      rows = items.map { |item| "| #{item.mark} | #{item.label.gsub('|', '\\|')} | #{item.number} |" }
      "#### #{section}\n\n#{['| | Form item | Test |', '|---|---|---|', *rows].join("\n")}"
    end
  end
end
