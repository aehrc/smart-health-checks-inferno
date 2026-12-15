# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/populate_test'

RSpec.describe SmartHealthChecksTestKit::PopulateTest, :runnable do
  let(:suite_id) { 'smart_health_checks_v040' }
  let(:recent) { (Date.today - 30).iso8601 }

  # Expressions and queries below are copied from questionnaire http://www.health.gov.au/assessments/mbs/715.
  let(:body_weight_item) do
    {
      expression: '%ObsBodyWeightValue',
      source: 'ObsBodyWeight',
      query: 'Observation?code=29463-7&_sort=-date&patient={{%patient.id}}',
      variables: [
        { name: 'ObsBodyWeightLatest',
          expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
        { name: 'ObsBodyWeightValue',
          expression: "%ObsBodyWeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='kg')).value" }
      ]
    }
  end

  def populate_test(item)
    Class.new(Inferno::Test) do
      include SmartHealthChecksTestKit::PopulateTest

      id :populate_test_spec

      define_method(:scratch_resources) { scratch[:group_resources] ||= {} }

      run { perform_populate_test(**item) }
    end
  end

  def run_with(item, resources)
    test = populate_test(item)
    Inferno::Repositories::Tests.new.insert(test)
    run(test, {}, { group_resources: { all: resources } })
  ensure
    Inferno::Repositories::Tests.new.remove(test) if test
  end

  def observation(code:, **elements)
    FHIR::Observation.new(
      status: 'final',
      code: { coding: [{ system: 'http://loinc.org', code: }] },
      subject: { reference: 'Patient/pat-1' },
      **elements
    )
  end

  def body_weight(**elements)
    observation(code: '29463-7', **elements)
  end

  let(:kilograms) { { value: 70, unit: 'kg', system: 'http://unitsofmeasure.org', code: 'kg' } }

  it 'passes when a fetched Body Weight has a value in kg' do
    result = run_with(body_weight_item, [body_weight(valueQuantity: kilograms, effectiveDateTime: recent)])

    expect(result.result).to eq('pass'), result.result_message
  end

  it 'does not pass when the form filters out the only fetched Body Weight' do
    pounds = { value: 154, unit: 'lb', system: 'http://unitsofmeasure.org', code: '[lb_av]' }
    result = run_with(body_weight_item, [body_weight(valueQuantity: pounds, effectiveDateTime: recent)])

    expect(result.result).not_to eq('pass')
  end

  it "does not pass on a fetched resource the form's query would not return" do
    head_circumference = observation(code: '9843-4', valueQuantity: kilograms, effectiveDateTime: recent)
    result = run_with(body_weight_item, [head_circumference])

    expect(result.result).not_to eq('pass')
  end

  it 'skips saying no resource matches when the group fetched nothing' do
    result = run_with(body_weight_item, [])

    expect(result.result).to eq('skip')
    expect(result.result_message).to match(/No Observation resources matching .*code=29463-7/)
  end

  it "skips saying no resource matches when none fits the form's query" do
    result = run_with(body_weight_item, [observation(code: '9843-4', valueQuantity: kilograms)])

    expect(result.result).to eq('skip')
    expect(result.result_message).to match(/No Observation resources matching/)
  end

  it 'skips saying none can fill the item when matching resources lack the element' do
    result = run_with(body_weight_item, [body_weight(effectiveDateTime: recent), body_weight(effectiveDateTime: recent)])

    expect(result.result).to eq('skip')
    expect(result.result_message).to match(/None of the 2 matching Observation resources can fill this item/)
  end

  context 'with no HTTP stubs' do
    {
      'a fillable resource' => -> { [body_weight(valueQuantity: kilograms)] },
      'no resources' => -> { [] },
      'a resource that cannot fill the item' => -> { [body_weight] }
    }.each do |fetched, resources|
      it "sends no request for #{fetched}" do
        result = run_with(body_weight_item, instance_exec(&resources))

        expect(result.result).to be_in(%w[pass skip]), result.result_message
        expect(a_request(:any, /.*/)).not_to have_been_made
      end
    end
  end
end
