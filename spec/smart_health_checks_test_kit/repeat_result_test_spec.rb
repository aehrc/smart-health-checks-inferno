# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/questionnaire_tests/repeat_result_test'

module RepeatResultSpec
  SOURCE_TESTS = {
    create: { id: :stub_create_test, title: 'Server creates Condition' },
    patch: { id: :stub_fhirpath_patch_test, title: 'Server patches Condition' }
  }.freeze

  SOURCE_OUTCOMES = {
    passes: proc { pass },
    fails: proc { assert false, 'Server returned 400' },
    skips: proc { skip 'No Condition resource provided' },
    errors: proc { raise 'Unexpected response body' }
  }.freeze

  class Suite < Inferno::TestSuite
    id :repeat_result_spec_suite

    SOURCE_TESTS.each do |interaction, source|
      SOURCE_OUTCOMES.each do |outcome, source_run|
        group do
          id :"#{interaction}_#{outcome}"
          run_as_group

          test(id: source[:id]) do
            title source[:title]
            run(&source_run)
          end
          test(id: :repeat_test) do
            include SmartHealthChecksTestKit::RepeatResultTest

            run { repeat_result_of source[:id] }
          end
        end
      end

      group do
        id :"#{interaction}_absent"
        run_as_group

        test(id: :repeat_test) do
          include SmartHealthChecksTestKit::RepeatResultTest

          run { repeat_result_of source[:id] }
        end
      end

      # The layouts of a generated group with form item tests: the two tests sit in sibling sub-groups, and with
      # several listed forms the repeating test sits one level deeper, in its form's sub-group.
      SOURCE_OUTCOMES.merge(absent: nil).each do |outcome, source_run|
        group do
          id :"nested_#{interaction}_#{outcome}"
          run_as_group

          group do
            id :fhir_api
            if source_run
              test(id: source[:id]) do
                title source[:title]
                run(&source_run)
              end
            end
          end
          group do
            id :form_items
            test(id: :repeat_test) do
              include SmartHealthChecksTestKit::RepeatResultTest

              run { repeat_result_of source[:id] }
            end
          end
        end

        group do
          id :"per_form_#{interaction}_#{outcome}"
          run_as_group

          group do
            id :fhir_api
            if source_run
              test(id: source[:id]) do
                title source[:title]
                run(&source_run)
              end
            end
          end
          group do
            id :form_items
            group do
              id :form_items_health_check
              test(id: :repeat_test) do
                include SmartHealthChecksTestKit::RepeatResultTest

                run { repeat_result_of source[:id] }
              end
            end
          end
        end
      end
    end

    group do
      id :body_height
      run_as_group

      test(id: :stub_create_test) do
        title 'Server creates Body Height'
        run { assert false, 'Server returned 422' }
      end
      %i[can_create_length_height can_create_height].each do |repeat_test_id|
        test(id: repeat_test_id) do
          include SmartHealthChecksTestKit::RepeatResultTest

          run { repeat_result_of :stub_create_test }
        end
      end
    end
  end

  Suite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::RepeatResultTest do
  let(:test_session) { repo_create(:test_session, test_suite_id: 'repeat_result_spec_suite') }
  let(:results_repo) { Inferno::Repositories::Results.new }

  def run_group(group_base_id)
    group = Inferno::Repositories::TestGroups.new.find("repeat_result_spec_suite-#{group_base_id}")
    test_run = Inferno::Repositories::TestRuns.new.create(test_session_id: test_session.id, test_group_id: group.id)
    Inferno::TestRunner.new(test_session:, test_run:).run(group)
    group
  end

  def run_test(test)
    test_run = Inferno::Repositories::TestRuns.new.create(test_session_id: test_session.id, test_id: test.id)
    Inferno::TestRunner.new(test_session:, test_run:).run(test)
  end

  def test_in(group, test_base_id)
    group.all_descendants.find { |runnable| runnable.id.end_with?("-#{test_base_id}") }
  end

  def result_of(group, test_base_id = 'repeat_test')
    results_repo.current_result_for_test_session(test_session.id, test_id: test_in(group, test_base_id).id)
  end

  { '' => 'in its group', 'nested_' => 'in the sibling sub-group',
    'per_form_' => "in the sibling of its form's parent sub-group" }.each do |layout, place|
    RepeatResultSpec::SOURCE_TESTS.each do |interaction, source|
      context "when repeating the #{interaction} test #{place}" do
        it "passes when the #{interaction} test passed" do
          result = result_of(run_group("#{layout}#{interaction}_passes"))

          expect(result.result).to eq('pass')
          expect(result.result_message).to include(source[:title])
        end

        it "fails, naming the #{interaction} test and its message, when the #{interaction} test failed" do
          result = result_of(run_group("#{layout}#{interaction}_fails"))

          expect(result.result).to eq('fail')
          expect(result.result_message).to include(source[:title], 'Server returned 400')
        end

        it "fails, naming the #{interaction} test and its message, when the #{interaction} test raised an error" do
          result = result_of(run_group("#{layout}#{interaction}_errors"))

          expect(result.result).to eq('fail')
          expect(result.result_message).to include(source[:title], 'Unexpected response body')
        end

        it "skips, naming the #{interaction} test and its message, when the #{interaction} test skipped" do
          result = result_of(run_group("#{layout}#{interaction}_skips"))

          expect(result.result).to eq('skip')
          expect(result.result_message).to include(source[:title], 'No Condition resource provided')
        end

        it "skips when its group has no such #{interaction} test" do
          result = result_of(run_group("#{layout}#{interaction}_absent"))

          expect(result.result).to eq('skip')
          expect(result.result_message).to include(source[:id].to_s)
        end

        it "skips when the #{interaction} test passed in an earlier run but not in this one" do
          group = run_group("#{layout}#{interaction}_passes")
          run_test(test_in(group, 'repeat_test'))
          result = result_of(group)

          expect(result.result).to eq('skip')
          expect(result.result_message).to include(source[:title], 'did not run')
        end

        it "sends no request of its own while repeating the #{interaction} test" do
          result = result_of(run_group("#{layout}#{interaction}_passes"))

          expect(result.requests).to be_empty
          expect(a_request(:any, /.*/)).not_to have_been_made
        end
      end
    end
  end

  it 'gives both Body Height create tests the result of their one shared create test' do
    group = run_group('body_height')
    length_height = result_of(group, 'can_create_length_height')
    height = result_of(group, 'can_create_height')

    expect([length_height.result, height.result]).to eq(%w[fail fail])
    expect(height.result_message).to eq(length_height.result_message)
  end
end
