# frozen_string_literal: true

module SmartHealthChecksTestKit
  module QuestionnaireGenerator
    # The hand-kept parts of the health check's item tests, by linkId. Items of other forms have none.
    module ItemOverrides
      # Labels of the agreed test names that the label rule does not give.
      LABELS = {
        'obs-bmi-newresult' => 'BMI > New result',
        'obs-bmi-lastresult' => 'BMI > Last result value',
        'cvdrisk-bmi-height-decimal' => 'CVD risk > Height',
        'cvdrisk-bmi-weight-decimal' => 'CVD risk > Weight',
        '818ce640-c8dd-457d-b607-3aaa8da38524' => 'CVD risk > Systolic blood pressure',
        '333007c7-47a9-482b-af11-e55484abf2ae' => 'CVD risk > Smoking status',
        'bp-newbp-systolic' => 'Blood pressure > New result',
        'bp-lastbp-systolic' => 'Blood pressure > Last result value systolic',
        'bp-lastbp-diastolic' => 'Blood pressure > Last result value diastolic',
        '99932a93-8135-47b2-933b-fd751b34b7af' => 'Cholesterol > Total Cholesterol',
        'c14b4513-1e20-461d-97f4-4631711adc65' => 'Cholesterol > HDL Cholesterol',
        'cvdrisk-totalhdlratio' => 'Cholesterol > Ratio of total cholesterol to HDL cholesterol',
        'cvdrisk-hba1c-mmol-decimal' => 'Additional diabetes details > Glycated haemoglobin (HbA1c)',
        'cvdrisk-uacr-decimal' => 'Additional diabetes details > uACR',
        'cvdrisk-egfr-decimal' => 'Additional diabetes details > eGFR'
      }.freeze

      # Elements of the item's own group that the agreed test names give and the element rule does not: profile
      # slices the form picks by code, and dates the form only filters by.
      ELEMENTS = {
        'bp-lastbp-systolic' => ['component:SystolicBP.value'],
        'bp-lastbp-diastolic' => ['component:DiastolicBP.value'],
        '818ce640-c8dd-457d-b607-3aaa8da38524' => ['component:SystolicBP.value', 'effective'],
        'cvdrisk-bmi-weight-decimal' => %w[value effective],
        'cvdrisk-bmi-height-decimal' => %w[value effective]
      }.freeze

      DIAGNOSIS_PRESENCE = 'Only element presence is checked, on a fetched problem: the test checks neither the diagnosis code ' \
                           "nor the form's filter on active and confirmed status."
      # Items whose expression fhirpath-rb cannot evaluate, so their tests check only that these elements are present.
      # `elements` name them for the title; `paths` are the FHIRPath paths the test evaluates.
      PRESENCE_ONLY = {
        'history-atrial-fibrillation-boolean' => { elements: ['code'], paths: ['code'], note: DIAGNOSIS_PRESENCE },
        '1c1eea28-6c82-4b7b-aaa3-8655ce70f2fd' => { elements: ['code'], paths: ['code'], note: DIAGNOSIS_PRESENCE },
        'cvdrisk-diabetes-years-integer' => {
          elements: %w[onset code], paths: ['onset.ofType(dateTime)', 'code'], note: DIAGNOSIS_PRESENCE
        },
        '56ef44bb-3d1d-4972-aad1-834b69185d61' => {
          elements: ['extension[url=http://hl7.org/fhir/StructureDefinition/individual-recordedSexOrGender]'],
          paths: ["extension('http://hl7.org/fhir/StructureDefinition/individual-recordedSexOrGender')"],
          note: "Only element presence is checked, on the Patient: the test does not apply the form's filters on the " \
                "extension's type and end date."
        }
      }.freeze

      # Description notes the agreed run-time behaviour needs.
      NOTES = {
        'obs-bmi-newresult' => ['The weight typed into the form is a sample of 70 kg; the height comes from the server.'],
        'cvdrisk-totalhdlratio' => ['The test calculates the ratio from a Total Cholesterol and an HDL Cholesterol result of ' \
                                    'one patient. It does not check the recorded ratio result the form falls back to.']
      }.freeze

      # Items whose elements the Patient profile does not mark Must Support, so their tests are optional.
      OPTIONAL = %w[
        311d83bb-f22e-4f60-9b50-b6e38dd2059b eb2a59ed-9632-4df1-b5b1-1e85c3b4b7cf
        d6253253-a124-494e-a1d8-7ce02c69ec11 c520e213-5313-42c3-860a-d30206620290
      ].freeze

      # Typed answers a test evaluates the item with, by the linkId of the answered item.
      SAMPLE_ANSWERS = {
        'obs-bmi-newresult' => { 'obs-weight-newresult' => { 'valueDecimal' => 70 } }
      }.freeze

      # Items that calculate from two queries of one group: the test pairs results of the two, and the form's other
      # queries give it nothing.
      PAIRED_QUERIES = {
        'cvdrisk-totalhdlratio' => %w[ObsTotalCholesterol ObsHDLCholesterol]
      }.freeze
    end
  end
end
