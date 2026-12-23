# frozen_string_literal: true

require 'open3'

RSpec.describe 'The committed generated questionnaire tests' do
  repo_root = File.expand_path('../..', __dir__)
  suite_dir = File.join(repo_root, 'lib/smart_health_checks_test_kit/generated/v0.4.0-wip-forms')
  files_by_kind = {
    populate: 'shc_body_weight/shc_body_weight_form_item_weight_last_result_value_test.rb',
    presence_only: 'condition/condition_form_item_diabetes_test.rb',
    paired: 'shc_body_weight/shc_body_weight_form_item_bmi_last_result_value_test.rb',
    create: 'shc_body_weight/shc_body_weight_form_item_weight_new_result_test.rb',
    search: 'questionnaire_response/questionnaire_response_latest_completed_health_check_search_test.rb'
  }
  loader = <<~RUBY
    require 'inferno/config/application'
    require 'inferno/utils/migration'
    Inferno::Utils::Migration.new.run
    require 'inferno'
    loaded = %w[PopulateTest RepeatResultTest LatestCompletedHealthCheckSearchTest].select do |name|
      defined?(SmartHealthChecksTestKit) && SmartHealthChecksTestKit.const_defined?(name, false)
    end
    abort "Loaded before the generated tests: \#{loaded.join(', ')}" if loaded.any?
    ARGV.each { |path| require path }
  RUBY

  files_by_kind.each do |kind, file|
    it "loads the #{kind} test #{File.basename(file)} in a fresh Ruby process, through its own requires" do
      output, status = Open3.capture2e({ 'APP_ENV' => 'test' }, 'bundle', 'exec', 'ruby', '-e', loader, File.join(suite_dir, file),
                                       chdir: repo_root)

      expect(status.exitstatus).to eq(0), output
    end
  end
end
