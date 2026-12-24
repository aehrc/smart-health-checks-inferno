# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/populate_test'

module PopulateSpec
  # Shortened from the expressions and queries of questionnaire http://www.health.gov.au/assessments/mbs/715.
  WEIGHT = { source: 'ObsBodyWeight', query: 'Observation?code=29463-7&_sort=-date&patient={{%patient.id}}' }.freeze
  HEIGHT = { source: 'ObsBodyHeight', query: 'Observation?code=8302-2&_sort=-date&patient={{%patient.id}}' }.freeze
  VARIABLES = [
    { name: 'ObsBodyWeightLatest', expression: "%ObsBodyWeight.entry.resource.where(status = 'final').first()" },
    { name: 'ObsBodyWeightValue', expression: "%ObsBodyWeightLatest.value.where(exists(code='kg')).value" },
    { name: 'ObsBodyHeightLatest', expression: "%ObsBodyHeight.entry.resource.where(status = 'final').first()" },
    { name: 'ObsBodyHeightValue', expression: "%ObsBodyHeightLatest.value.where(exists(code='cm')).value" }
  ].freeze

  class PopulateTestCase < Inferno::Test
    include SmartHealthChecksTestKit::PopulateTest

    id :populate_spec_test

    def scratch_resources
      scratch[:own_resources]
    end
  end
  PopulateTestCase.add_self_to_repository

  class Suite < Inferno::TestSuite
    id :populate_spec_suite
    input :url
    fhir_client { url :url }

    group do
      id :form_items

      test do
        id :search
        run do
          fhir_search('Observation', params: { _include: 'Observation:subject' })
          found = resource.entry.map(&:resource)
          scratch[:own_resources] = { all: found }
          scratch[:earlier_resources] = { all: found }
        end
      end

      test from: :populate_spec_test do
        id :populate
        run { perform_populate_test(expression: '%ObsBodyWeightValue', variables: VARIABLES, **WEIGHT) }
      end

      test from: :populate_spec_test do
        id :show
        run { perform_show_test(expression: "%patient.gender = 'female'", source: 'patient', type: 'Patient') }
      end

      test from: :populate_spec_test do
        id :presence
        run { perform_presence_test(elements: ['birthDate'], type: 'Patient') }
      end

      test from: :populate_spec_test do
        id :paired
        run do
          perform_paired_populate_test(
            expression: '(%ObsBodyWeightValue/((%ObsBodyHeightValue/100).power(2))).round(1)',
            own: WEIGHT,
            earlier: { scratch_key: :earlier_resources, group: 'Body Height', **HEIGHT },
            variables: VARIABLES
          )
        end
      end
    end
  end

  Suite.add_self_to_repository
end

RSpec.describe SmartHealthChecksTestKit::PopulateTest, :runnable do
  let(:suite_id) { 'populate_spec_suite' }
  let(:url) { 'http://example.org/fhir' }

  def observation(loinc_code, value, unit, patient: 'pat-1')
    FHIR::Observation.new(
      status: 'final',
      code: { coding: [{ system: 'http://loinc.org', code: loinc_code }] },
      subject: { reference: "Patient/#{patient}" },
      valueQuantity: { value:, unit:, system: 'http://unitsofmeasure.org', code: unit }
    )
  end

  def stub_search(resources)
    bundle = FHIR::Bundle.new(type: 'searchset', entry: resources.map { |resource| { resource: } })
    stub_request(:get, /#{url}/).to_return(status: 200, body: bundle.to_json)
  end

  # The result of each populate test after the group's search returned `resources`.
  def results_with(*resources)
    stub_search(resources)
    group = suite.groups.first
    run(group, { url: })
    group.tests.drop(1).to_h { |test| [test.id.split('-').last.to_sym, result_of(test)] }
  end

  def result_of(test)
    Inferno::Repositories::Results.new.current_result_for_test_session(test_session.id, test_id: test.id).result
  end

  it 'passes each kind of test on matching data' do
    patient = FHIR::Patient.new(id: 'pat-1', gender: 'female', birthDate: '1980-01-01')

    expect(results_with(patient, observation('29463-7', 70, 'kg'), observation('8302-2', 170, 'cm')))
      .to eq(populate: 'pass', show: 'pass', presence: 'pass', paired: 'pass')
  end

  it 'passes no test when the matching resources lack the data the form reads' do
    results = results_with(FHIR::Patient.new(id: 'pat-1'), observation('29463-7', 154, '[lb_av]'), observation('8302-2', 170, 'cm'))

    expect(results).to eq(populate: 'skip', show: 'skip', presence: 'skip', paired: 'skip')
  end

  it 'passes no test when the search returned nothing' do
    expect(results_with.values).to all(eq('skip'))
  end

  it 'does not pass a paired test on results of two patients' do
    results = results_with(observation('29463-7', 70, 'kg'), observation('8302-2', 170, 'cm', patient: 'pat-2'))

    expect(results).to include(populate: 'pass', paired: 'skip')
  end
end
