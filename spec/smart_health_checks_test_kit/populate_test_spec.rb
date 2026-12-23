# frozen_string_literal: true

require_relative '../../lib/smart_health_checks_test_kit/populate_test'

RSpec.describe SmartHealthChecksTestKit::PopulateTest, :runnable do
  let(:suite_id) { 'smart_health_checks_v040_wip_forms' }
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

  def populate_test(item, perform)
    Class.new(Inferno::Test) do
      include SmartHealthChecksTestKit::PopulateTest

      id :populate_test_spec

      define_method(:scratch_resources) { scratch[:group_resources] ||= {} }

      run { send(perform, **item) }
    end
  end

  def run_with(item, resources, perform: :perform_populate_test)
    test = populate_test(item, perform)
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

  it 'says what the expression gives and for which resource' do
    unfilled = body_weight(id: 'weight-1', effectiveDateTime: recent)
    filled = body_weight(id: 'weight-2', valueQuantity: kilograms, effectiveDateTime: recent)
    result = run_with(body_weight_item, [unfilled, filled])

    expect(result.result_message).to eq('`%ObsBodyWeightValue` gives 70 for Observation/weight-2.')
  end

  it 'shows the whole result when the expression gives an element with children' do
    item = { expression: '%patient.identifier', source: 'patient', type: 'Patient' }
    patient = FHIR::Patient.new(id: 'pat-1', identifier: [{ system: 'http://example.org/ids', value: '42' }])
    result = run_with(item, [patient])

    expect(result.result_message)
      .to eq('`%patient.identifier` gives `{"system":"http://example.org/ids","value":"42"}` for Patient/pat-1.')
  end

  it 'says the resource has no id when it has none' do
    result = run_with(body_weight_item, [body_weight(valueQuantity: kilograms, effectiveDateTime: recent)])

    expect(result.result_message).to eq('`%ObsBodyWeightValue` gives 70 for Observation (no id).')
  end

  it 'names the resource that makes the condition of a show test true' do
    item = { expression: "%patient.gender = 'female'", source: 'patient', type: 'Patient' }
    patients = [FHIR::Patient.new(id: 'pat-1', gender: 'male'), FHIR::Patient.new(id: 'pat-2', gender: 'female')]
    result = run_with(item, patients, perform: :perform_show_test)

    expect(result.result).to eq('pass'), result.result_message
    expect(result.result_message).to eq("The form's condition `%patient.gender = 'female'` is true for Patient/pat-2.")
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
    expect(result.result_message).to eq('None of the 2 matching Observation resources can fill this item: ' \
                                        '`%ObsBodyWeightValue` gives no value for any of them.')
  end

  it 'passes Abatement date from a confirmed problem through its item population context' do
    item = {
      expression: '%ConditionRepeat.abatement.ofType(dateTime).toString().substring(0,10).toDate()',
      source: 'Condition',
      query: 'Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item',
      variables: [{ name: 'ConditionRepeat',
                    expression: "%Condition.entry.resource.where(verificationStatus.coding.all(code.empty() or code='confirmed'))" }]
    }
    resolved = FHIR::Condition.new(
      category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-category', code: 'problem-list-item' }] }],
      verificationStatus: { coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-ver-status', code: 'confirmed' }] },
      abatementDateTime: '2024-03-01'
    )

    expect(run_with(item, [resolved]).result).to eq('pass')
  end

  context 'when fhirpath-rb cannot evaluate the expression' do
    let(:condition_item) do
      {
        expression: "%Condition.entry.resource.code.memberOf('https://healthterminologies.gov.au/fhir/ValueSet/atrial-fibrillation-1')",
        source: 'Condition',
        query: 'Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item'
      }
    end
    let(:problem) do
      FHIR::Condition.new(
        category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-category', code: 'problem-list-item' }] }],
        code: { coding: [{ system: 'http://snomed.info/sct', code: '49436004' }] }
      )
    end

    it 'skips with the error in the message' do
      result = run_with(condition_item, [problem])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/Not implemented: memberOf/)
    end

    it 'skips when a variable the expression reads cannot be evaluated' do
      item = body_weight_item.merge(variables: [{ name: 'ObsBodyWeightValue', expression: '%ObsBodyWeight.entry.resource.value.memberOf(%undefined)' }])
      result = run_with(item, [body_weight(valueQuantity: kilograms)])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/ObsBodyWeightValue/)
    end
  end

  it 'ignores form variables the item does not read' do
    unread = { name: 'ObsBodyHeightValue', expression: "%ObsBodyHeight.entry.resource.code.memberOf('http://example.org/vs')" }
    item = body_weight_item.merge(variables: [unread, *body_weight_item[:variables]])
    result = run_with(item, [body_weight(valueQuantity: kilograms)])

    expect(result.result).to eq('pass'), result.result_message
  end

  it 'leaves typed answers empty' do
    item = {
      expression: '%weight',
      source: 'ObsBodyWeight',
      query: 'Observation?code=29463-7&_sort=-date&patient={{%patient.id}}',
      variables: [{ name: 'weight', expression: "%resource.item.where(linkId='weight').answer.value" }]
    }
    result = run_with(item, [body_weight(valueQuantity: kilograms)])

    expect(result.result).to eq('skip')
  end

  context 'with Patient items the feasibility check could not fill from sample data' do
    let(:pensioner_card_item) do
      {
        expression: "%patient.identifier.where(type.coding.exists(system='http://terminology.hl7.org/CodeSystem/v2-0203' and code='PEN')).value",
        source: 'patient',
        type: 'Patient'
      }
    end
    let(:closing_the_gap_item) do
      {
        expression: "%patient.extension.where(url='http://hl7.org.au/fhir/StructureDefinition/closing-the-gap-registration').value",
        source: 'patient',
        type: 'Patient'
      }
    end
    let(:patient) do
      FHIR::Patient.new(
        id: 'pat-1',
        identifier: [{ type: { coding: [{ system: 'http://terminology.hl7.org/CodeSystem/v2-0203', code: 'PEN' }] },
                       system: 'http://ns.servicesaustralia.gov.au/pensioner-crn', value: '123456789A' }],
        extension: [{ url: 'http://hl7.org.au/fhir/StructureDefinition/closing-the-gap-registration', valueBoolean: false }]
      )
    end

    it 'passes Pensioner Card Number from a Patient with a PEN identifier' do
      result = run_with(pensioner_card_item, [patient])

      expect(result.result).to eq('pass'), result.result_message
    end

    it 'passes Closing the Gap from a Patient registered as false' do
      result = run_with(closing_the_gap_item, [patient])

      expect(result.result).to eq('pass'), result.result_message
    end

    it 'passes No fixed address through its item population context' do
      item = {
        expression: "%HomeAddressRepeat.extension('http://hl7.org.au/fhir/StructureDefinition/no-fixed-address').value",
        source: 'patient',
        type: 'Patient',
        variables: [{ name: 'HomeAddressRepeat',
                      expression: "%patient.address.where(all(use='home' and (type.empty() or type!='postal')))" }]
      }
      homeless = FHIR::Patient.new(
        address: [{ use: 'home',
                    extension: [{ url: 'http://hl7.org.au/fhir/StructureDefinition/no-fixed-address', valueBoolean: true }] }]
      )

      expect(run_with(item, [homeless]).result).to eq('pass')
    end

    it 'skips Pensioner Card Number from a Patient without one' do
      result = run_with(pensioner_card_item, [FHIR::Patient.new(id: 'pat-2')])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/None of the 1 matching Patient resources can fill this item/)
    end
  end

  context 'with the Pathology Result patient search results' do
    let(:total_cholesterol_item) do
      {
        expression: '%ObsTotalCholesterolLatestCurrent.value.value',
        source: 'ObsTotalCholesterol',
        query: 'Observation?code=14647-2&_sort=-date&patient={{%patient.id}}',
        variables: [
          { name: 'ObsTotalCholesterolLatest',
            expression: "%ObsTotalCholesterol.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
          { name: 'ObsTotalCholesterolLatestCurrent',
            expression: '%ObsTotalCholesterolLatest.where(effective > (now() - 5 years))' }
        ]
      }
    end
    let(:hba1c_item) do
      {
        expression: '%hba1cMmolDecimalPrepop',
        source: 'ObsHbA1C',
        query: 'Observation?code=59261-8&_sort=-date&patient={{%patient.id}}',
        variables: [
          { name: 'ObsHbA1CLatest',
            expression: "%ObsHbA1C.entry.resource.where(status = 'final' or status = 'amended' or status = 'corrected').first()" },
          { name: 'hba1cMmolDecimalPrepop',
            expression: '%ObsHbA1CLatest.where(effective > (now() - 12 months)).value.value' }
        ]
      }
    end
    let(:mmol_per_litre) { { value: 5.2, unit: 'mmol/L', system: 'http://unitsofmeasure.org', code: 'mmol/L' } }
    let(:pathology_results) do
      [
        observation(code: '14647-2', valueQuantity: mmol_per_litre, effectiveDateTime: recent),
        observation(code: '2093-3', valueQuantity: mmol_per_litre, effectiveDateTime: recent)
      ]
    end

    it 'passes Total Cholesterol from the result with its LOINC code' do
      result = run_with(total_cholesterol_item, pathology_results)

      expect(result.result).to eq('pass'), result.result_message
    end

    it 'skips HbA1c when no result has its LOINC code' do
      result = run_with(hba1c_item, pathology_results)

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No Observation resources matching .*code=59261-8/)
    end
  end

  context 'with presence-only items, whose expressions fhirpath-rb cannot evaluate' do
    let(:problem_list_query) do
      'Condition?patient={{%patient.id}}&category=http://terminology.hl7.org/CodeSystem/condition-category|problem-list-item'
    end
    let(:diabetes_item) { { elements: ['code'], query: problem_list_query } }

    def run_presence(item, resources)
      run_with(item, resources, perform: :perform_presence_test)
    end

    def problem(**elements)
      FHIR::Condition.new(
        category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-category', code: 'problem-list-item' }] }],
        **elements
      )
    end

    let(:asthma) { { coding: [{ system: 'http://snomed.info/sct', code: '195967001' }] } }

    it 'passes Diabetes from a problem with a code that is not a diabetes code' do
      result = run_presence(diabetes_item, [problem(code: asthma)])

      expect(result.result).to eq('pass'), result.result_message
    end

    context 'with Years since diabetes diagnosis' do
      let(:diabetes_years_item) { { elements: ['onset.ofType(dateTime)', 'code'], query: problem_list_query } }

      it 'skips naming the elements when no problem has an onsetDateTime' do
        result = run_presence(diabetes_years_item, [problem(code: asthma, onsetAge: { value: 40 }), problem(code: asthma)])

        expect(result.result).to eq('skip')
        expect(result.result_message)
          .to eq('None of the 2 matching Condition resources has all of `onset.ofType(dateTime)`, `code`.')
      end

      it 'passes when one problem has both an onsetDateTime and a code' do
        result = run_presence(diabetes_years_item,
                              [problem(code: asthma), problem(id: 'dm-1', code: asthma, onsetDateTime: '2015-06-01')])

        expect(result.result).to eq('pass'), result.result_message
        expect(result.result_message)
          .to eq('Condition/dm-1 has `onset.ofType(dateTime)`: 2015-06-01, ' \
                 '`code`: `{"coding":[{"system":"http://snomed.info/sct","code":"195967001"}]}`.')
      end
    end

    context 'with Sex assigned at birth' do
      let(:recorded_sex_url) { 'http://hl7.org/fhir/StructureDefinition/individual-recordedSexOrGender' }
      let(:sex_at_birth_item) { { elements: ["extension('#{recorded_sex_url}')"], type: 'Patient' } }

      it 'passes from a Patient with the recordedSexOrGender extension' do
        recorded = FHIR::Patient.new(
          extension: [{ url: recorded_sex_url,
                        extension: [{ url: 'value', valueCodeableConcept: { coding: [{ system: 'http://snomed.info/sct', code: '248152002' }] } }] }]
        )

        result = run_presence(sex_at_birth_item, [recorded])

        expect(result.result).to eq('pass'), result.result_message
      end

      it 'skips from a Patient without the recordedSexOrGender extension' do
        result = run_presence(sex_at_birth_item, [FHIR::Patient.new(gender: 'female')])

        expect(result.result).to eq('skip')
        expect(result.result_message).to match(/None of the 1 matching Patient resources has all of `extension\(/)
      end
    end

    {
      'History of atrial fibrillation' => ['code'],
      'Diabetes' => ['code'],
      'Years since diabetes diagnosis' => ['onset.ofType(dateTime)', 'code']
    }.each do |item_name, elements|
      it "evaluates only the element paths of #{item_name}, never a memberOf expression" do
        evaluated = []
        allow(Fhirpath).to receive(:evaluate).and_wrap_original do |original, resource, expression, *rest|
          evaluated << expression
          original.call(resource, expression, *rest)
        end

        run_presence({ elements:, query: problem_list_query }, [problem(code: asthma, onsetDateTime: '2015-06-01')])

        expect(evaluated).not_to be_empty
        expect(evaluated).to all(satisfy { |expression| elements.include?(expression) })
        expect(evaluated.grep(/memberOf/)).to be_empty
      end
    end

    it "skips saying no resource matches when no problem fits the form's query" do
      encounter_diagnosis = FHIR::Condition.new(
        category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-category', code: 'encounter-diagnosis' }] }],
        code: asthma
      )
      result = run_presence(diabetes_item, [encounter_diagnosis])

      expect(result.result).to eq('skip')
      expect(result.result_message).to match(/No Condition resources matching the form's query .*problem-list-item/)
    end

    {
      'a problem with a code' => -> { [problem(code: asthma)] },
      'no resources' => -> { [] },
      'a problem without a code' => -> { [problem] }
    }.each do |fetched, resources|
      it "sends no request for #{fetched}" do
        result = run_presence(diabetes_item, instance_exec(&resources))

        expect(result.result).to be_in(%w[pass skip]), result.result_message
        expect(a_request(:any, /.*/)).not_to have_been_made
      end
    end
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
