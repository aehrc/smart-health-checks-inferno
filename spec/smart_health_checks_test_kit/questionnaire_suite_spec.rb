# frozen_string_literal: true

require 'yaml'

RSpec.describe 'The questionnaire item tests of the loaded Smart Health Checks v0.4.0-wip-forms suite' do
  let(:suite) { Inferno::Repositories::TestSuites.new.find('smart_health_checks_v040_wip_forms') }
  let(:tests) { suite.all_descendants.select { |runnable| runnable < Inferno::Entities::Test } }
  let(:form_item_tests) { tests.select { |test| test.id.to_s.include?('_form_item_') } }
  let(:listed_titles) do
    names_file = File.expand_path('../../lib/smart_health_checks_test_kit/questionnaire_generator/test_names.yml', __dir__)
    YAML.load_file(names_file).transform_values { |names| names.values.sort }
  end
  let(:search_title) do
    'Server returns completed health checks for QuestionnaireResponse search by patient + questionnaire + status'
  end

  it 'are exactly the titles of test_names.yml, each under the group the file lists it for' do
    titles_by_group = form_item_tests.group_by { |test| test.parent.parent.title.delete_suffix(' Tests') }
                                     .transform_values { |group_tests| group_tests.map(&:title).sort }

    expect(titles_by_group).to eq(listed_titles)
  end

  it 'are optional only for the four elements the Patient profile does not mark Must Support' do
    expect(form_item_tests.select(&:optional?).map(&:title)).to contain_exactly(
      'Can populate noFixedAddress (boolean) in Home address > No fixed address',
      'Can populate identifier.value (string) in Medicare number > Number',
      'Can populate identifier.value (string) in Medicare number > Reference number',
      'Can populate identifier.period.end (dateTime) in Medicare number > Expiry'
    )
  end

  it 'read an optional patient + questionnaire + status search, held once, last in FHIR API of Questionnaire Response Tests' do
    searches = tests.select { |test| test.title == search_title }
    expect(searches.size).to eq(1)

    search = searches.first
    expect(search).to be_optional
    expect(search.parent.title).to eq('FHIR API')
    expect(search.parent.parent.title).to eq('Questionnaire Response Tests')
    expect(search.parent.tests.last).to eq(search)
  end

  it 'replace the "Used in questionnaires" text, which no suite, group, sub-group or test description holds' do
    traced = [suite, *suite.all_descendants].select { |runnable| runnable.description.to_s.include?('Used in questionnaires') }

    expect(traced.map(&:id)).to be_empty
  end
end
