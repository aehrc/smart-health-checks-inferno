# frozen_string_literal: true

require 'json'

RSpec.describe 'Questionnaire usage tracing' do
  let(:repo_root) { File.expand_path('..', __dir__) }

  it 'is turned off in config.basic.json' do
    config = JSON.parse(File.read(File.join(repo_root, 'config.basic.json')))

    expect(config.dig('configs', 'generic', 'questionnaire_usage_tracing')).to be(false)
  end
end
