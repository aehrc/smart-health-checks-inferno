# frozen_string_literal: true

module SmartHealthChecksTestKit
  # Gives a test the result that a sibling test in its group got in the same run.
  module RepeatResultTest
    def repeat_result_of(source_test_id)
      source_test = sibling_test(source_test_id)
      skip "This group has no test '#{source_test_id}' to repeat the result of." if source_test.nil?

      source_result = result_in_current_run(source_test)
      case source_result&.result
      when 'pass' then pass "'#{source_test.title}' passed."
      when 'fail', 'error' then assert false, "'#{source_test.title}' failed: #{source_result.result_message}"
      when 'skip' then skip "'#{source_test.title}' skipped: #{source_result.result_message}"
      else skip "'#{source_test.title}' did not run in this test run."
      end
    end

    private

    def sibling_test(source_test_id)
      group = self.class.parent
      # Sub-groups are not run on their own, so the test to repeat can sit in another one of the group that is.
      group = group.parent until group.run_as_group?
      [group, *group.groups].flat_map(&:tests).find { |test| test.id.to_s.end_with?("-#{source_test_id}") }
    end

    def result_in_current_run(source_test)
      test_run = Inferno::Repositories::TestRuns.new.last_test_run(test_session_id)
      Inferno::Repositories::Results.new.result_for_test_run(test_id: source_test.id, test_run_id: test_run.id)
    end
  end
end
