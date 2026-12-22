# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/outer_groups/form_items_summary'

# The generated suite registers the group too, once it has been generated with it.
summary_group = SmartHealthChecksTestKit::FormItemsSummaryGroup
summary_group.add_self_to_repository unless Inferno::Repositories::TestGroups.new.exists?(summary_group.id)

module FormItemsSummarySpec
  class Suite < Inferno::TestSuite
    id :form_items_summary_spec_suite

    group do
      id :patient
      title 'Patient Tests'

      test do
        id :patient_read_test
        title 'Server returns Patient'
        run { pass }
      end
      test do
        id :patient_form_item_name_test
        title 'Can populate name (HumanName) in Name'
        description "Form item **Name**, in the Patient details section.\nThe form pre-fills it."
        run { pass }
      end
      test do
        id :patient_form_item_age_test
        title 'Can populate birthDate (date) in Age'
        description "Form item **Age**, in the Patient details section.\nThe form pre-fills it."
        run { skip_if scratch[:age].nil?, 'No birthDate' }
      end
    end
    group do
      id :weight
      title 'Body Weight Tests'

      test do
        id :weight_form_item_new_result_test
        title 'Can create Body Weight from Weight > New result'
        description "Form item **Weight > New result**, in the Examination section.\nThe form creates it."
        run { assert false, 'Server returned 422' }
      end
      test do
        id :weight_form_item_in_progress_test
        title 'Can populate status (code) in A | B'
        description "Form item **A | B**.\nThe form pre-fills it."
        run { pass }
      end
    end

    group from: :smart_health_checks_form_items_summary
  end

  Suite.add_self_to_repository

  # The first group holds items of the health check only, though the list in the specs below starts with the other form.
  class TwoFormSuite < Inferno::TestSuite
    id :form_items_summary_spec_two_form_suite

    group do
      id :weight
      title 'Body Weight Tests'

      group do
        id :form_items_aboriginal_torres_strait_islander_health_check
        title 'Health Check'

        test do
          id :weight_form_item_last_result_test
          title 'Can populate value (Quantity) in Weight > Last result'
          description "Form item **Weight > Last result**, in the Examination section.\nThe form pre-fills it."
          run { assert false, 'No value' }
        end
      end
    end
    group do
      id :patient
      title 'Patient Tests'

      group do
        id :form_items_made_up_second_form
        title 'Made-up Second Form'

        test do
          id :patient_form_item_made_up_second_form_name_test
          title 'Can populate name (HumanName) in Name'
          description "Form item **Name**, in the Patient details section.\nThe form pre-fills it."
          run { pass }
        end
      end
      group do
        id :form_items_aboriginal_torres_strait_islander_health_check
        title 'Health Check'

        test do
          id :patient_form_item_name_test
          title 'Can populate name (HumanName) in Name'
          description "Form item **Name**, in the Patient details section.\nThe form pre-fills it."
          run { skip 'No name' }
        end
      end
    end

    group from: :smart_health_checks_form_items_summary
  end

  TwoFormSuite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::FormItemsSummaryGroup do
  let(:suite) { FormItemsSummarySpec::Suite }
  let(:test_session) { repo_create(:test_session, test_suite_id: suite.id) }

  def run_group(group, scratch = {})
    test_run = Inferno::Repositories::TestRuns.new.create(test_session_id: test_session.id, test_group_id: group.id)
    Inferno::TestRunner.new(test_session:, test_run:).run(group, scratch)
  end

  def summary
    group = suite.groups.last
    run_group(group)
    Inferno::Repositories::Results.new.current_result_for_test_session(test_session.id, test_id: group.tests.first.id)
  end

  it 'shows a tick, a skip mark or a cross for each form item, by form section' do
    suite.groups.first(2).each { |group| run_group(group) }
    result = summary

    expect(result.result).to eq('pass')
    expect(result.result_message).to eq(<<~MARKDOWN.strip)
      **2 of 4** form items work with this server's data, 1 skipped and 1 failed.

      ✅ works · ⏭️ skipped: no data to check the item · ❌ failed

      #### Patient details

      | | Form item | Test |
      |---|---|---|
      | ✅ | Name | 1.02 |
      | ⏭️ | Age | 1.03 |

      #### Examination

      | | Form item | Test |
      |---|---|---|
      | ❌ | Weight > New result | 2.01 |

      #### Other

      | | Form item | Test |
      |---|---|---|
      | ✅ | A \\| B | 2.02 |
    MARKDOWN
  end

  it 'leaves an empty box for the items that have not run in this session' do
    run_group(suite.groups.first)

    expect(summary.result_message).to include(
      "**1 of 4** form items work with this server's data, 1 skipped and 0 failed. 2 have no result yet.",
      '❌ failed · ⬜ no result yet: its group has not run in this session',
      '| ⬜ | Weight > New result |'
    )
  end

  it 'uses the latest result of an item that ran more than once' do
    run_group(suite.groups.first)
    run_group(suite.groups.first, { age: 40 })

    expect(summary.result_message).to include('| ✅ | Age |')
  end

  it 'skips with an instruction when no form item test has run yet' do
    result = summary

    expect(result.result).to eq('skip')
    expect(result.result_message).to include('Run the other groups first')
  end

  it 'sends no request' do
    run_group(suite.groups.first)

    result = summary

    expect(result.result).to eq('pass')
    expect(result.requests).to be_empty
    expect(a_request(:any, /.*/)).not_to have_been_made
  end

  context 'with two forms listed' do
    let(:suite) { FormItemsSummarySpec::TwoFormSuite }

    before do
      stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS',
                 %w[MadeUpSecondForm AboriginalTorresStraitIslanderHealthCheck])
    end

    it 'shows the legend once, then the totals and tables of each form under its title, in list order' do
      suite.groups.first(2).each { |group| run_group(group) }

      expect(summary.result_message).to eq(<<~MARKDOWN.strip)
        ✅ works · ⏭️ skipped: no data to check the item · ❌ failed

        ### Made-up Second Form

        **1 of 1** form items work with this server's data, 0 skipped and 0 failed.

        #### Patient details

        | | Form item | Test |
        |---|---|---|
        | ✅ | Name | 2.1.01 |

        ### Health Check

        **0 of 2** form items work with this server's data, 1 skipped and 1 failed.

        #### Examination

        | | Form item | Test |
        |---|---|---|
        | ❌ | Weight > Last result | 1.1.01 |

        #### Patient details

        | | Form item | Test |
        |---|---|---|
        | ⏭️ | Name | 2.2.01 |
      MARKDOWN
    end

    it 'passes when only one of the forms has a result, and counts the missing results of the other form there' do
      run_group(suite.groups.first)
      result = summary

      expect(result.result).to eq('pass')
      expect(result.result_message).to include(
        '❌ failed · ⬜ no result yet: its group has not run in this session',
        "**0 of 1** form items work with this server's data, 0 skipped and 0 failed. 1 have no result yet.",
        "**0 of 2** form items work with this server's data, 0 skipped and 1 failed. 1 have no result yet."
      )
    end

    it 'skips when no form item test of any form has run yet' do
      expect(summary.result).to eq('skip')
    end
  end

  it 'describes the checklist without naming one form, as the suite can cover several' do
    expect("#{described_class.short_description} #{described_class.description}").not_to include('health check')
  end
end
