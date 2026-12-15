# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/populate_test'

RSpec.describe SmartHealthChecksTestKit::PopulateTest, :runnable do
  let(:suite_id) { 'smart_health_checks_v040' }

  # Expressions, queries and linkIds below are copied from questionnaire http://www.health.gov.au/assessments/mbs/715.
  let(:body_height_query) { 'Observation?code=8302-2&_sort=-date&patient={{%patient.id}}' }
  let(:body_height_latest) do
    { name: 'ObsBodyHeightLatest',
      expression: "%ObsBodyHeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
  end
  let(:body_height_value) do
    { name: 'ObsBodyHeightValue',
      expression: "%ObsBodyHeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='cm')).value" }
  end
  let(:patient_group) { { source: 'patient', type: 'Patient', scratch_key: :patient_resources, group: 'Patient' } }

  let(:bmi_new_result_item) do
    {
      expression: '(%weight/((iif(%height.exists(), %height, %ObsBodyHeightValue.where(%ObsBodyHeightDateString.toDate() > (%patient.birthDate + 18 years)))/100).power(2))).round(1)',
      own: { source: 'ObsBodyHeight', query: body_height_query },
      earlier: patient_group,
      variables: [
        body_height_latest,
        { name: 'height', expression: "repeat(item).where(linkId='obs-height-newresult').answer.value" },
        { name: 'weight', expression: "repeat(item).where(linkId='obs-weight-newresult').answer.value" },
        body_height_value,
        { name: 'ObsBodyHeightDateString', expression: '%ObsBodyHeightLatest.effective.toString().substring(0,10)' }
      ],
      answers: { 'obs-weight-newresult' => { 'valueDecimal' => 70 } }
    }
  end

  def paired_test(item)
    Class.new(Inferno::Test) do
      include SmartHealthChecksTestKit::PopulateTest

      id :paired_populate_test_spec

      define_method(:scratch_resources) { scratch[:own_group_resources] ||= {} }

      run { perform_paired_populate_test(**item) }
    end
  end

  def run_with(item, own:, earlier: nil)
    scratch = { own_group_resources: { all: own } }
    scratch[item[:earlier][:scratch_key]] = { all: earlier } if earlier
    test = paired_test(item)
    Inferno::Repositories::Tests.new.insert(test)
    run(test, {}, scratch)
  ensure
    Inferno::Repositories::Tests.new.remove(test) if test
  end

  def patient(id, birth_date)
    FHIR::Patient.new(id:, birthDate: birth_date)
  end

  def body_height(patient_id, centimetres, effective)
    FHIR::Observation.new(
      status: 'final',
      code: { coding: [{ system: 'http://loinc.org', code: '8302-2' }] },
      subject: { reference: "Patient/#{patient_id}" },
      valueQuantity: { value: centimetres, unit: 'cm', system: 'http://unitsofmeasure.org', code: 'cm' },
      effectiveDateTime: effective
    )
  end

  context 'with BMI > New result' do
    it 'gives 24.2 from a sample weight of 70 kg and a 170 cm height measured after the patient turned 18' do
      result = run_with(bmi_new_result_item, own: [body_height('adult', 170, '2020-05-01')],
                                             earlier: [patient('adult', '1980-01-01')])

      expect(result.result).to eq('pass'), result.result_message
      expect(result.result_message).to include('24.2')
    end

    it 'skips for a child patient, as the form uses only a height measured after the patient turned 18' do
      result = run_with(bmi_new_result_item, own: [body_height('child', 120, '2022-05-01')],
                                             earlier: [patient('child', '2015-01-01')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/None of the 1 Observation and Patient pairs can fill this item/)
    end
  end
end
