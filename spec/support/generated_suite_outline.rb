# frozen_string_literal: true

# Prints, as YAML, the form item tests, sub-groups, per-form sub-groups and empty Form Items Summary of the generated suite in the folder
# ARGV[0], generated for the Questionnaire IDs that follow it. Runs in its own process, because the committed suite has the same id.

require 'yaml'
require 'inferno/config/application'
require 'inferno/utils/migration'
Inferno::Utils::Migration.new.run
require 'inferno'

suite_dir, *questionnaire_ids = ARGV
# Inferno registers runnables this way too, but only for the suites in the kit's lib folder.
registration = TracePoint.new(:end) do |trace|
  trace.self.add_self_to_repository if trace.self < Inferno::Entities::Test || trace.self < Inferno::Entities::TestGroup
end
registration.enable { require File.join(suite_dir, 'smart_health_checks_test_suite.rb') }

SmartHealthChecksTestKit::QuestionnaireGenerator.send(:remove_const, :QUESTIONNAIRE_IDS)
SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS = questionnaire_ids

own_id = ->(runnable) { runnable.id.to_s.split('-').last }
file_names = Dir.glob(File.join(suite_dir, '*', '*_test.rb')).to_h { |path| [File.read(path)[/^\s*id :(\w+)/, 1], File.basename(path)] }
suite = SmartHealthChecksTestKit::SmartHealthChecksV040_WIP_FORMS::SmartHealthChecksTestSuite
suite.assign_short_ids
split_groups = suite.groups.flat_map(&:groups).select { |group| group.groups.any? }

groups = split_groups.map do |group|
  form_items_group = group.groups.last
  form_items = form_items_group.all_descendants.select { |runnable| runnable < Inferno::Entities::Test }.map do |test|
    { 'id' => own_id.call(test), 'title' => test.title, 'file_name' => file_names[own_id.call(test)] }
  end
  forms = form_items_group.groups.map do |form|
    { 'id' => own_id.call(form), 'title' => form.title, 'description' => form.description, 'tests' => form.tests.map(&own_id) }
  end
  { 'id' => own_id.call(group), 'sub_groups' => group.groups.map(&own_id), 'form_items' => form_items,
    'description' => (form_items_group.description if forms.any?), 'forms' => forms.presence }.compact
end

puts YAML.dump(
  'search_tests' => suite.all_descendants.map(&own_id).grep(/latest_completed/),
  'groups' => groups,
  'summary' => SmartHealthChecksTestKit::FormItemsChecklist.new(suite, 'no-session').to_s
)
