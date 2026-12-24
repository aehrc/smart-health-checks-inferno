# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

RSpec.describe 'rake smart_health_checks:generate' do
  it 'writes a suite folder' do
    Dir.mktmpdir do |kit|
      repo_root = File.expand_path('../..', __dir__)
      sources = %w[Rakefile config lib .env.test] + Dir.glob('*.json', base: repo_root)
      FileUtils.cp_r(sources.map { |name| File.join(repo_root, name) }, kit)

      output, status = Open3.capture2e({ 'APP_ENV' => 'test' }, 'bundle', 'exec', 'rake', 'smart_health_checks:generate', chdir: kit)

      expect(status).to be_success, output
      expect(File).to be_directory(File.join(kit, 'lib/smart_health_checks_test_kit/generated/v0.4.0-wip-forms'))
    end
  end
end
