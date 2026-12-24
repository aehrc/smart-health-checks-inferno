# frozen_string_literal: true

require 'yaml'
require_relative '../../lib/smart_health_checks_test_kit/questionnaire_generator/item_texts'
require_relative '../support/ig_package'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemTexts do
  let(:names) { YAML.load_file(described_class::NAMES_FILE) }

  def texts(items: IGPackage.items, **tables)
    described_class.new(items:, ig_resources: IGPackage.resources, **tables).texts
  end

  def text(link_id)
    texts.find { |candidate| candidate.item.link_id == link_id }
  end

  it 'gives each item of the health check its listed name' do
    expect(texts.to_h { |text| [text.item.link_id, text.title] }).to eq(names.values.reduce(:merge))
  end

  it 'describes an item the form fills by its label, section, expression and place in the form' do
    expect(text('obs-weight-lastresult').description).to include(
      'Form item **Weight > Last result value**, in the Examination section.',
      '%ObsBodyWeightValue',
      'http://www.health.gov.au/assessments/mbs/715',
      'Path: Examination > Weight > Last result value',
      '`initialExpression`'
    )
  end

  it 'describes an item the form writes by the resource it creates' do
    expect(text('obs-weight-newresult').description).to include('The form creates a Body Weight', '`templateExtract`')
  end

  it 'names an item the list does not hold' do
    later_item = IGPackage.items.find { |item| item.link_id == 'obs-weight-lastresult' }.with(link_id: 'a-later-item')

    expect(texts(items: [*IGPackage.items, later_item]).last.title).to eq('Can populate value (Quantity) in Weight > Last result value')
  end

  it 'raises when the title of an item differs from its listed name' do
    names['Patient'].transform_values! { 'Another name' }

    expect { texts(names:) }.to raise_error(/titles differ/)
  end

  it 'raises when an item is in another group than the list says' do
    names['Condition'].merge!(names.delete('Patient'))

    expect { texts(names:) }.to raise_error(/other groups/)
  end

  it 'raises when the list names an item the form does not have' do
    names['Patient']['a-removed-item'] = 'Can populate name (HumanName) in Gone'

    expect { texts(names:) }.to raise_error(/a-removed-item/)
  end

  it 'raises when an override names an item the form does not have' do
    expect { texts(labels: described_class::LABELS.merge('a-removed-item' => 'Gone')) }.to raise_error(/a-removed-item/)
  end

  it 'raises when the form reads an extension that has no known type' do
    expect { texts(extension_types: {}) }.to raise_error(/neither the IG package nor the extension type table/)
  end
end
