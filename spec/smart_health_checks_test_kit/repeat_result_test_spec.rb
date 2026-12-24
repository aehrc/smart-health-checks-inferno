# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/repeat_result_test'

module RepeatResultSpec
  SOURCE_RUNS = {
    pass: proc { pass },
    fail: proc { assert false, 'Server returned 400' },
    error: proc { raise 'Unexpected response body' },
    skip: proc { skip 'No Condition resource provided' }
  }.freeze

  class Suite < Inferno::TestSuite
    id :repeat_result_spec_suite

    SOURCE_RUNS.each do |outcome, source_run|
      group do
        id outcome
        run_as_group

        group do
          id :fhir_api
          test do
            id :create_test
            title 'Server creates Condition'
            run(&source_run)
          end
        end
        group do
          id :form_items
          test do
            include SmartHealthChecksTestKit::RepeatResultTest

            id :repeat_test
            run { repeat_result_of :create_test }
          end
        end
      end
    end

    group do
      id :absent
      run_as_group

      test do
        include SmartHealthChecksTestKit::RepeatResultTest

        id :repeat_test
        run { repeat_result_of :create_test }
      end
    end
  end

  Suite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::RepeatResultTest, :runnable do
  let(:suite_id) { 'repeat_result_spec_suite' }

  def result_after(runnable, group_id)
    run(runnable)
    test = find_test(suite, "#{group_id}-repeat_test")
    Inferno::Repositories::Results.new.current_result_for_test_session(test_session.id, test_id: test.id).result
  end

  def group(id)
    suite.groups.find { |group| group.id.end_with?("-#{id}") }
  end

  { pass: 'pass', fail: 'fail', error: 'fail', skip: 'skip' }.each do |source_result, repeated_result|
    it "gives #{repeated_result} when the source test in the sibling sub-group gave #{source_result}" do
      expect(result_after(group(source_result), "#{source_result}-form_items")).to eq(repeated_result)
    end
  end

  it 'skips when its group has no source test' do
    expect(result_after(group(:absent), 'absent')).to eq('skip')
  end

  it 'skips when the source test passed in an earlier run but not in this one' do
    run(group(:pass))

    expect(result_after(find_test(suite, 'pass-form_items-repeat_test'), 'pass-form_items')).to eq('skip')
  end
end
