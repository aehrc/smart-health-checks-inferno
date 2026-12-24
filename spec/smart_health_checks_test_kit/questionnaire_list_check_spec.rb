# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/list_check'
require_relative '../support/ig_package'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ListCheck do
  def check(ids)
    stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', ids)
    described_class.new(IGPackage.resources).run
  end

  it 'accepts the health check' do
    expect { check(['AboriginalTorresStraitIslanderHealthCheck']) }.not_to raise_error
  end

  {
    'is empty' => [[], /empty/],
    'repeats an ID' => [%w[AboriginalTorresStraitIslanderHealthCheck] * 2, /repeats/],
    'names a form the package does not hold' => [%w[MissingForm], /MissingForm/],
    'names a form that must be assembled first' => [%w[AssemblyInstructions], /assembled/]
  }.each do |problem, (ids, message)|
    it "raises when the list #{problem}" do
      expect { check(ids) }.to raise_error(message)
    end
  end
end
