# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/populate_test'

RSpec.describe SmartHealthChecksTestKit::PopulateTest, :runnable do
  let(:suite_id) { 'smart_health_checks_v040_wip_forms' }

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

  context 'with CVD risk > Height' do
    let(:cvd_height_item) do
      {
        expression: 'iif(%height.exists() and %CVDHeightNewResultDate.toDate() > (%patient.birthDate + 18 years), (%height/100).round(2), %bmiHeightDecimalPrepop)',
        own: { source: 'ObsBodyHeight', query: body_height_query },
        earlier: patient_group,
        variables: [
          body_height_latest,
          { name: 'height', expression: "repeat(item).where(linkId='obs-height-newresult').answer.value" },
          { name: 'CVDHeightNewResultDate', expression: "repeat(item).where(linkId='obs-height-newdate').answer.value" },
          { name: 'bmiHeightDecimalPrepop', expression: '%ObsBodyHeightLatest.where(effective > (%patient.birthDate + 18 years)).value.value/100' }
        ]
      }
    end

    it 'gives the height in metres of its own adult patient' do
      result = run_with(cvd_height_item, own: [body_height('adult', 170, '2020-05-01')],
                                         earlier: [patient('child', '2015-01-01'), patient('adult', '1980-01-01')])

      expect(result.result).to eq('pass'), result.result_message
      expect(result.result_message).to include('1.7')
    end

    it 'does not take the birth date of another patient' do
      result = run_with(cvd_height_item, own: [body_height('child', 120, '2022-05-01')],
                                         earlier: [patient('adult', '1980-01-01'), patient('child', '2015-01-01')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/None of the 1 Observation and Patient pairs can fill this item/)
    end
  end

  context 'with no HTTP stubs' do
    it 'sends no request' do
      result = run_with(bmi_new_result_item, own: [body_height('adult', 170, '2020-05-01')],
                                             earlier: [patient('adult', '1980-01-01')])

      expect(result.result).to eq('pass'), result.result_message
      expect(a_request(:any, /.*/)).not_to have_been_made
    end
  end

  context 'when the later group runs alone' do
    it 'skips naming the Patient group when no Patient results were saved' do
      result = run_with(bmi_new_result_item, own: [body_height('adult', 170, '2020-05-01')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No results of the Patient group were saved earlier in this test run/)
    end
  end

  context 'with BMI > Last result value' do
    let(:bmi_last_result_item) do
      {
        expression: '(%ObsBodyWeightValue/((%ObsBodyHeightValue/100).power(2))).round(1)',
        own: { source: 'ObsBodyWeight', query: 'Observation?code=29463-7&_sort=-date&patient={{%patient.id}}' },
        earlier: { source: 'ObsBodyHeight', query: body_height_query, scratch_key: :shc_body_height_resources, group: 'Body Height' },
        variables: [
          body_height_latest,
          { name: 'ObsBodyWeightLatest',
            expression: "%ObsBodyWeight.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
          { name: 'ObsBodyWeightValue',
            expression: "%ObsBodyWeightLatest.value.where(exists(system='http://unitsofmeasure.org' and code='kg')).value" },
          body_height_value
        ]
      }
    end

    def body_weight(patient_id, kilograms)
      FHIR::Observation.new(
        status: 'final',
        code: { coding: [{ system: 'http://loinc.org', code: '29463-7' }] },
        subject: { reference: "Patient/#{patient_id}" },
        valueQuantity: { value: kilograms, unit: 'kg', system: 'http://unitsofmeasure.org', code: 'kg' },
        effectiveDateTime: '2024-05-01'
      )
    end

    it 'gives 24.2 from a 170 cm height and a 70 kg weight of the same patient' do
      result = run_with(bmi_last_result_item, own: [body_weight('pat-a', 70)], earlier: [body_height('pat-a', 170, '2024-05-01')])

      expect(result.result).to eq('pass'), result.result_message
      expect(result.result_message).to include('24.2')
    end

    it 'does not pair a height of one patient with a weight of another' do
      result = run_with(bmi_last_result_item, own: [body_weight('pat-b', 70)], earlier: [body_height('pat-a', 170, '2024-05-01')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/None of the 1 Observation resources shares a patient with the 1 Observation resources saved by the Body Height group/)
    end

    it 'skips naming the Body Height group when the Body Weight group runs alone' do
      result = run_with(bmi_last_result_item, own: [body_weight('pat-a', 70)])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No results of the Body Height group were saved earlier in this test run/)
    end

    it "skips when the Body Height group saved only heights the form's query would not return" do
      snomed_height = body_height('pat-a', 170, '2024-05-01')
      snomed_height.code = { coding: [{ system: 'http://snomed.info/sct', code: '50373000' }] }
      result = run_with(bmi_last_result_item, own: [body_weight('pat-a', 70)], earlier: [snomed_height])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No Observation resources matching the form's query `Observation\?code=8302-2.*` were found in the results of the Body Height group/)
    end

    it "skips when this group fetched no weight the form's query would return" do
      result = run_with(bmi_last_result_item, own: [], earlier: [body_height('pat-a', 170, '2024-05-01')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No Observation resources matching the form's query `Observation\?code=29463-7.*` were found in this group's earlier search results/)
    end

    it 'does not pair a height and a weight that name no patient' do
      weight = body_weight('pat-a', 70).tap { |observation| observation.subject = nil }
      height = body_height('pat-a', 170, '2024-05-01').tap { |observation| observation.subject = nil }
      result = run_with(bmi_last_result_item, own: [weight], earlier: [height])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/shares a patient/)
    end
  end

  context 'with Cholesterol > Ratio of total cholesterol to HDL cholesterol, which pairs two queries of its own group' do
    let(:cholesterol_ratio_item) do
      {
        expression: '(%ObsTotalCholesterolLatest.value.value/%ObsHDLCholesterolLatest.value.value).round(2)',
        own: { source: 'ObsTotalCholesterol', query: 'Observation?code=14647-2&_sort=-date&patient={{%patient.id}}' },
        earlier: { source: 'ObsHDLCholesterol', query: 'Observation?code=14646-4&_sort=-date&patient={{%patient.id}}',
                   scratch_key: :own_group_resources, group: 'Observation Pathology Result' },
        variables: [
          { name: 'ObsTotalCholesterolLatest',
            expression: "%ObsTotalCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
          { name: 'ObsHDLCholesterolLatest',
            expression: "%ObsHDLCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" }
        ]
      }
    end

    it 'skips saying no resource matches, without asking to run its own group first, when the group fetched nothing' do
      result = run_with(cholesterol_ratio_item, own: [])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/\ANo Observation resources matching the form's query `Observation\?code=1464[67]-[24]&.*` were found in this group's earlier search results\.\z/)
      expect(result.result_message).not_to include('Run the')
    end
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
