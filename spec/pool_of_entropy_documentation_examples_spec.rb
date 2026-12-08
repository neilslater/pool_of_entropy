# frozen_string_literal: true

require 'spec_helper'
require 'yard'

describe PoolOfEntropy do
  before do
    allow(SecureRandom).to receive(:random_bytes) { |length| 'S' * length }
    stub_const('Webcam', Struct.new(:image_bytes).new("\xff\0image".b))
  end

  it 'mixes the webcam String bytes in the customised example' do
    YARD.parse('lib/**/*.rb')
    actual = run_example(YARD::Registry.at('PoolOfEntropy').tags(:example).last)
    expected = described_class.new(size: 4, blank: true, seeds: ['My Name', Webcam.image_bytes])
    expected.rand(20)
    expect(actual.rand).to eql expected.rand
  end

  # Parse only explicitly selected YARD examples from the two public classes.
  # The webcam loop is illustrative: run one iteration and skip its delay.
  ['PoolOfEntropy', 'PoolOfEntropy::CorePRNG'].each do |class_name|
    context "with #{class_name}" do
      let(:examples) do
        YARD.parse('lib/**/*.rb')
        YARD::Registry.at(class_name).tags(:example)
      end

      it 'has public examples' do
        expect(examples).not_to be_empty
      end

      it 'runs the documented examples' do
        examples.each do |example|
          expect { run_example(example) }.not_to raise_error
        end
      end
    end
  end

  def run_example(example)
    code = example.text.sub('loop do', '1.times do').sub('sleep 5', 'nil')
    context = Object.new.instance_eval { binding }
    context.eval(code, __FILE__, __LINE__)
    context.local_variable_get(:prng)
  end
end
