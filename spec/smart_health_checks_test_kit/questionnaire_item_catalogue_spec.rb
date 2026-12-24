# frozen_string_literal: true

require_relative '../support/ig_package'

RSpec.describe SmartHealthChecksTestKit::QuestionnaireGenerator::ItemCatalogue do
  it 'lists the health check as the only questionnaire to test' do
    expect(SmartHealthChecksTestKit::QuestionnaireGenerator::QUESTIONNAIRE_IDS).to eq(['AboriginalTorresStraitIslanderHealthCheck'])
  end

  context 'with the health check' do
    def item(link_id)
      IGPackage.items.find { |candidate| candidate.link_id == link_id }
    end

    it 'tells what the form does with an item' do
      kinds = {
        'obs-weight-lastresult' => :populate,
        'obs-bmi-newresult' => :calculate,
        '96dc7c22-d003-459c-8a56-f6cd182fc077' => :show,
        'obs-weight-newresult' => :create,
        'allergysummary' => :update
      }

      expect(kinds.keys.to_h { |link_id| [link_id, item(link_id).kind] }).to eq(kinds)
    end

    it 'puts an item in the group it reads from, and records the query and the elements' do
      expect(item('obs-weight-lastresult')).to have_attributes(
        group: have_attributes(title: 'Observation Body Weight'),
        earlier_group: nil,
        expression: '%ObsBodyWeightValue',
        bindings: [have_attributes(query: /code=29463-7/, elements: include('value.value'))]
      )
    end

    it 'records both groups of an item that reads two kinds of resource' do
      expect(item('obs-bmi-newresult'))
        .to have_attributes(group: have_attributes(title: 'Observation Body Height'), earlier_group: have_attributes(title: 'Patient'))
    end

    it 'puts a laboratory item in the Pathology Result group' do
      expect(item('cvdrisk-egfr-decimal').group.title).to eq('Observation Pathology Result')
    end

    it 'gives no entry to a hidden helper item' do
      expect(item('conditionId')).to be_nil
    end
  end

  context 'with a form of one item' do
    let(:usage) { InfernoSuiteGenerator::QuestionnaireUsage }

    # The items of a catalogue whose one item reads `reads` from each of `titles`, through its `extension`.
    def items(titles, type: 'string', query: nil, extension: 'initialExpression', reads: ['code'])
      groups = titles.map { |title| group(title) }
      item_uses = [usage::ItemUse.new(link_id: 'the-item', text: 'The item', extension:, reads:)]
      stub_sources(groups, form: one_item_form(type), query:, item_uses:)
      described_class.new(ig_resources: nil, groups: [*groups, pathology_group]).items
    end

    def stub_sources(groups, **source)
      sources = groups.map { |group| double(name: group.title, groups: [group], **source) }
      allow(usage).to receive(:sources).and_return(sources)
      allow(usage::Query).to receive(:in).and_return([])
    end

    def one_item_form(type)
      usage::Form.new('id' => 'AboriginalTorresStraitIslanderHealthCheck',
                      'item' => [{ 'linkId' => 'the-item', 'text' => 'The item', 'type' => type }])
    end

    def group(title, resource: title, profile_url: "https://example.org/#{title}")
      double(title:, resource:, profile_url:)
    end

    def pathology_group
      profile_url = SmartHealthChecksTestKit::QuestionnaireGenerator::LabMatcher::PATHOLOGY_RESULT_PROFILE
      group('Observation Pathology Result', resource: 'Observation', profile_url:)
    end

    it 'gives the item' do
      expect(items(['Condition'])).to contain_exactly(have_attributes(link_id: 'the-item', kind: :populate))
    end

    it 'raises when the form gives no item to test' do
      expect { items(['Condition'], type: 'group') }.to raise_error(/no form item test/)
    end

    it 'raises when the item reads from more than two groups' do
      expect { items(%w[Patient Condition Immunization]) }.to raise_error(/3 groups/)
    end

    it 'raises when no kind of test covers the way the form uses the item' do
      expect { items(['Condition'], extension: 'answerExpression') }.to raise_error(/no test kind/)
    end

    it 'raises when the form query filters on a parameter the populate tests cannot apply' do
      expect { items(['Condition'], query: 'Condition?onset-age=5') }.to raise_error(/onset-age/)
    end

    it 'raises when the item reads no element' do
      expect { items(['Condition'], reads: []) }.to raise_error(/no element/)
    end
  end
end
