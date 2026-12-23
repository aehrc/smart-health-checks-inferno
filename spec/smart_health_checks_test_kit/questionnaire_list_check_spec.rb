# frozen_string_literal: true

require 'fhir_models'
require 'inferno_suite_generator'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/generator'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::Generator do
  # Generates from a package that holds `forms`, with `ids` listed. A bad list stops it before it reads the suite metadata.
  def generate(ids, forms)
    stub_const('SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS', ids)
    ig_resources = InfernoSuiteGenerator::Generator::IGResources.new
    forms.each { |form| ig_resources.add(form) }
    template = File.expand_path('../../lib/smart_health_checks_test_kit/questionnaire_generator/item_test.rb.erb', __dir__)
    described_class.generate(nil, nil, template, ig_resources)
  end

  def form(id, url: "https://example.org/#{id}", **elements)
    FHIR::Questionnaire.new(id:, url:, **elements)
  end

  it 'stops generation when the package holds no Questionnaire with a listed ID' do
    expect { generate(%w[FirstForm MissingForm], [form('FirstForm')]) }
      .to raise_error(/no Questionnaire with the listed ID MissingForm/)
  end

  it 'stops generation when the list is empty' do
    expect { generate([], [form('FirstForm')]) }.to raise_error(/QUESTIONNAIRE_IDS is empty/)
  end

  it 'stops generation when the list repeats an ID' do
    expect { generate(%w[FirstForm SecondForm FirstForm], [form('FirstForm'), form('SecondForm')]) }
      .to raise_error(/QUESTIONNAIRE_IDS repeats FirstForm\z/)
  end

  it 'stops generation when two listed forms share a canonical URL' do
    forms = %w[FirstForm SecondForm].map { |id| form(id, url: 'https://example.org/shared') } << form('ThirdForm')

    expect { generate(%w[FirstForm SecondForm ThirdForm], forms) }
      .to raise_error(%r{FirstForm, SecondForm share the canonical URL https://example.org/shared})
  end

  context 'with the forms of the 0.4.0 package' do
    def package_forms
      generator = InfernoSuiteGenerator::Generator
      Dir.chdir(File.expand_path('../..', __dir__)) do
        Registry.register(:config_keeper, generator::GeneratorConfigKeeper.new(['./config.basic.json', './config.040-wip-forms.json']))
        generator::IGLoader.new(nil).load.get_resources_by_type('Questionnaire')
      end
    end

    # AssemblyInstructions names its sections in subQuestionnaire items, and Examination is one of those sections.
    %w[AssemblyInstructions Examination].each do |id|
      it "stops generation when #{id}, which must be assembled first, is listed" do
        expect { generate([id], package_forms) }.to raise_error(/Questionnaire #{id} must be assembled first/)
      end
    end
  end
end
