# frozen_string_literal: true

RSpec.describe 'The v0.4.0-wip-multi-forms suite' do
  let(:suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040_wip_multi_forms') }
  let(:wip_suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040_wip_forms') }
  let(:form_groups) { suite.all_descendants.select { |runnable| runnable.respond_to?(:form_position) } }

  def own_ids(suite) = suite.all_descendants.map { |runnable| runnable.id.to_s.split('-').last }

  it 'holds a sub-group per form, the health check first, as its config lists them' do
    expect(form_groups.map { |group| [group.form_position, group.title] }.uniq).to eq(
      [[0, 'Aboriginal and Torres Strait Islander Health Check'], [1, 'Made-up Second Form']]
    )
  end

  it 'holds the health check tests of the WIP forms suite, and the tests and search of the made-up form' do
    health_check_tests, made_up_tests = own_ids(suite).grep(/_form_item_/).partition { |id| !id.include?('made_up_second_form') }
    same_in_wip_suite = own_ids(wip_suite).grep(/_form_item_/).map { |id| id.sub('wip_forms', 'wip_multi_forms') }

    expect(health_check_tests).to match_array(same_in_wip_suite)
    expect(made_up_tests).not_to be_empty
    expect(own_ids(suite).grep(/_latest_completed_/).size).to eq(2)
  end

  it 'shows one part per form in its Form Items Summary, while the WIP forms suite shows one checklist' do
    summary = SmartHealthChecksTestKit::FormItemsChecklist.new(suite, 'no-session').to_s

    expect(summary.scan(/^### (.+)$/).flatten).to eq(['Aboriginal and Torres Strait Islander Health Check', 'Made-up Second Form'])
    expect(SmartHealthChecksTestKit::FormItemsChecklist.new(wip_suite, 'no-session').to_s).not_to match(/^### /)
  end

  it 'shares no full ID with the WIP forms suite' do
    full_ids = ->(suite) { suite.all_descendants.map { |runnable| runnable.id.to_s } }

    expect(full_ids.call(suite) & full_ids.call(wip_suite)).to be_empty
  end
end
