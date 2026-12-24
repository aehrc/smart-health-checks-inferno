# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/outer_groups/form_items_summary'

SmartHealthChecksTestKit::FormItemsSummaryGroup.add_self_to_repository

module FormItemsSummarySpec
  class Suite < Inferno::TestSuite
    id :form_items_summary_spec_suite

    group do
      id :patient

      test do
        id :patient_read_test
        title 'Server returns Patient'
        run { pass }
      end
      test do
        id :patient_form_item_name_test
        description 'Form item **Name**, in the Patient details section.'
        run { pass }
      end
      test do
        id :patient_form_item_age_test
        description 'Form item **Age**, in the Patient details section.'
        run { skip 'No birthDate' }
      end
    end
    group do
      id :weight

      test do
        id :weight_form_item_new_result_test
        description 'Form item **Weight > New result**, in the Examination section.'
        run { assert false, 'Server returned 422' }
      end
    end

    group from: :smart_health_checks_form_items_summary
  end

  Suite.add_self_to_repository

  class TwoFormSuite < Inferno::TestSuite
    id :form_items_summary_spec_two_form_suite

    { 'Health Check' => 1, 'Second Form' => 0 }.each do |form_title, position|
      group do
        id :"form_items_#{position}"
        title form_title
        define_singleton_method(:form_position) { position }

        test do
          id :"form_#{position}_form_item_name_test"
          description 'Form item **Name**, in the Patient details section.'
          run { pass }
        end
      end
    end

    group from: :smart_health_checks_form_items_summary
  end

  TwoFormSuite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::FormItemsSummaryGroup do
  let(:suite_id) { 'form_items_summary_spec_suite' }

  def summary
    run(suite.groups.last)
    test_id = suite.groups.last.tests.first.id
    Inferno::Repositories::Results.new.current_result_for_test_session(test_session.id, test_id:)
  end

  it 'lists the result of each form item test, by form section' do
    suite.groups.first(2).each { |group| run(group) }

    expect(summary).to have_attributes(
      result: 'pass',
      result_message: match(/1 of 3.*Patient details.*✅ \| Name.*⏭️ \| Age.*Examination.*❌ \| Weight > New result/m)
    )
  end

  it 'leaves an empty box for an item that has not run' do
    run(suite.groups.first)

    expect(summary.result_message).to include('⬜ | Weight > New result')
  end

  it 'skips when no form item test has run' do
    expect(summary.result).to eq('skip')
  end

  context 'with two forms listed' do
    let(:suite_id) { 'form_items_summary_spec_two_form_suite' }

    it 'lists the items under the title of each form, in list order' do
      run(suite.groups.first)

      expect(summary.result_message).to match(/### Second Form.*⬜ \| Name.*### Health Check.*✅ \| Name/m)
    end
  end
end
