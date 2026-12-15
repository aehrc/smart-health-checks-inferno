# frozen_string_literal: true

require 'json'

RSpec.describe 'Questionnaire usage tracing' do
  let(:repo_root) { File.expand_path('..', __dir__) }

  it 'is turned off in config.basic.json' do
    config = JSON.parse(File.read(File.join(repo_root, 'config.basic.json')))

    expect(config.dig('configs', 'generic', 'questionnaire_usage_tracing')).to be(false)
  end

  it 'leaves no "Used in questionnaires" text in the generated v0.4.0 suite' do
    generated_files = Dir.glob(File.join(repo_root, 'lib/smart_health_checks_test_kit/generated/v0.4.0/**/*')).select { |path| File.file?(path) }
    traced_files = generated_files.select { |path| File.read(path).include?('Used in questionnaires') }

    expect(generated_files).not_to be_empty
    expect(traced_files.map { |path| path.delete_prefix("#{repo_root}/") }).to be_empty
  end
end
