# frozen_string_literal: true

require_relative '../questionnaire_tests/form_items_checklist'

module SmartHealthChecksTestKit
  # Service group that shows in one place which questionnaire items work.
  class FormItemsSummaryGroup < Inferno::TestGroup
    id :smart_health_checks_form_items_summary
    title 'Form Items Summary'
    short_description 'Checklist of the health check form items, based on previous runs.'
    description %(
This service group shows one checklist of the health check form items that have a test in this suite. It sends
no requests: it reads the latest result of each form item test in this session, so run the other groups first.
Run it again to refresh the checklist.
    )
    run_as_group

    test do
      id :smart_health_checks_form_items_summary_checklist
      title 'Form items checklist'
      description %(
Shows a tick for each form item whose latest test result is a pass, a cross when the test skipped or failed, and
an empty box when the test has no result in this session. A cross can also mean that the server has no test data
for the item. This test passes once at least one form item test has run, whatever the results are.
      )

      run do
        checklist = FormItemsChecklist.new(self.class.suite, test_session_id)
        skip_if checklist.empty?, 'No form item test has run in this session yet. Run the other groups first.'

        pass checklist.to_s
      end
    end
  end
end
