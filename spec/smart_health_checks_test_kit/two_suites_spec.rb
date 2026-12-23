# frozen_string_literal: true

require 'yaml'

RSpec.describe 'The v0.4.0 and v0.4.0-wip-forms suites in one kit' do
  let(:current_suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040') }

  it 'keep the group and test IDs and titles of the v0.4.0 suite, in order, equal to the baseline' do
    baseline = YAML.load_file(File.expand_path('../fixtures/current_suite_outline_baseline.yml', __dir__))
    outline = current_suite.all_descendants.map { |runnable| { 'id' => runnable.id.to_s, 'title' => runnable.title } }

    expect(outline).to eq(baseline)
  end
end
