# frozen_string_literal: true

module SmartHealthChecksTestKit
  # A Markdown checklist of a suite's form item tests, from their latest results in a session.
  class FormItemsChecklist
    # The words the generator starts each form item test's description with.
    DESCRIPTION = /^Form item \*\*(?<label>.+?)\*\*(?:, in the (?<section>.+) section)?\.$/
    WORKS = '✅'
    DOES_NOT = '❌'
    UNCHECKED = '⬜'
    MARKS = { 'pass' => WORKS, 'skip' => DOES_NOT, 'fail' => DOES_NOT, 'error' => DOES_NOT }.freeze

    Item = Data.define(:label, :section, :number, :mark)

    def initialize(suite, test_session_id)
      @tests = tests_in(suite).select { |test| test.id.to_s.include?('_form_item_') }
      @test_session_id = test_session_id
    end

    def empty?
      items.all? { |item| item.mark == UNCHECKED }
    end

    def to_s
      [totals, "#{WORKS} works · #{DOES_NOT} the test skipped or failed · #{UNCHECKED} no result yet",
       *items.group_by(&:section).map { |section, listed| table(section, listed) }].join("\n\n")
    end

    private

    def items
      @items ||= @tests.map do |test|
        words = DESCRIPTION.match(test.description.to_s)
        Item.new(label: words ? words[:label] : test.title, section: (words && words[:section]) || 'Other',
                 number: test.short_id, mark: MARKS.fetch(latest_results[test.id.to_s], UNCHECKED))
      end
    end

    def tests_in(runnable)
      runnable.children.flat_map { |child| child < Inferno::Entities::Test ? [child] : tests_in(child) }
    end

    def latest_results
      @latest_results ||= Inferno::Repositories::Results.new
                                                        .current_results_for_test_session_and_runnables(@test_session_id, @tests)
                                                        .to_h { |result| [result.test_id.to_s, result.result] }
    end

    def totals
      counts = items.map(&:mark).tally
      "**#{counts.fetch(WORKS, 0)} of #{items.size}** form items work with this server's data, " \
        "#{counts.fetch(DOES_NOT, 0)} do not, and #{counts.fetch(UNCHECKED, 0)} are not checked yet."
    end

    def table(section, items)
      rows = items.map { |item| "| #{item.mark} | #{item.label.gsub('|', '\\|')} | #{item.number} |" }
      "#### #{section}\n\n#{['| | Form item | Test |', '|---|---|---|', *rows].join("\n")}"
    end
  end
end
