# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

RSpec.describe 'rake smart_health_checks:generate' do
  before(:context) do
    @kit = File.realpath(Dir.mktmpdir('shc-kit-copy'))
    repo_root = File.expand_path('../..', __dir__)
    sources = %w[Rakefile config lib .env.test] + Dir.glob('*.json', base: repo_root)
    FileUtils.cp_r(sources.map { |name| File.join(repo_root, name) }, @kit)
    FileUtils.mkdir(File.join(@kit, 'data'))
    FileUtils.mkdir(File.join(@kit, 'spec'))
    FileUtils.cp_r(File.join(repo_root, 'spec/fixtures'), File.join(@kit, 'spec'))
    @current_suite_before = current_suite_files
    2.times { run_in_kit('rake', 'smart_health_checks:generate') }
  end

  after(:context) { FileUtils.rm_rf(@kit) }

  def run_in_kit(*command)
    output, status = Open3.capture2e({ 'APP_ENV' => 'test' }, 'bundle', 'exec', *command, chdir: @kit)
    raise output unless status.success?

    output
  end

  def current_suite_files
    folder = File.join(@kit, 'lib/smart_health_checks_test_kit/generated/v0.4.0')
    Dir.glob('**/*.*', base: folder).to_h { |path| [path, File.read(File.join(folder, path))] }
  end

  it 'leaves every file of the current suite as it was' do
    after = current_suite_files
    changed = (@current_suite_before.keys | after.keys).reject { |path| @current_suite_before[path] == after[path] }

    expect(@current_suite_before).not_to be_empty
    expect(changed).to eq([])
  end

  %w[v0.4.0-wip-forms v0.4.0-wip-multi-forms].each do |folder|
    it "adds the #{folder} suite to the kit once, however often it runs" do
      main_file = File.read(File.join(@kit, 'lib/smart_health_checks_test_kit.rb'))
      wip_suite = "smart_health_checks_test_kit/generated/#{folder}/smart_health_checks_test_suite"

      expect(main_file.scan("require_relative '#{wip_suite}'").size).to eq(1)
      expect(File).to exist(File.join(@kit, 'lib', "#{wip_suite}.rb"))
    end
  end

  it 'makes the kit list the current suite and the two WIP forms suites' do
    list_suites = <<~RUBY
      require 'inferno/config/application'
      require 'inferno/utils/migration'
      Inferno::Utils::Migration.new.run
      require 'inferno'
      Inferno::Application.finalize!
      Inferno::Repositories::TestSuites.new.all.each { |suite| puts "SUITE \#{suite.id} | \#{suite.title}" }
    RUBY

    expect(run_in_kit('ruby', '-e', list_suites).lines(chomp: true)).to include(
      'SUITE smart_health_checks_v040 | Smart Health Checks v0.4.0',
      'SUITE smart_health_checks_v040_wip_forms | Smart Health Checks v0.4.0-wip-forms',
      'SUITE smart_health_checks_v040_wip_multi_forms | Smart Health Checks v0.4.0-wip-multi-forms'
    )
  end
end
