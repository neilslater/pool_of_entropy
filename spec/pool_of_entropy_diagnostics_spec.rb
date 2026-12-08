# frozen_string_literal: true

require 'spec_helper'
require 'pp'

describe PoolOfEntropy do
  let(:marker) { 'SYNTHETIC_PRIVATE_INPUT' }
  let(:state) { marker.ljust(192, '.') }
  let(:core) { PoolOfEntropy::CorePRNG.new(3, state, 1) }
  let(:pool) { described_class.new(size: 3, blank: true, seeds: [marker]).modify_all(marker).modify_next(marker) }

  shared_examples 'redacted diagnostics' do |representation|
    it 'omits internals from inspect and pretty printing' do
      expect([generator.inspect, PP.pp(generator, +'').chomp]).to all eq representation
    end

    it 'omits internals when logged as an object' do
      output = format('generator=%p', generator)
      expect(output).to eq "generator=#{generator.inspect}"
    end

    it 'redacts the receiver in automatic frozen-object errors' do
      generator.freeze
      error = captured_error { generator.send(:initialize) }
      expect([error.class, error.full_message.include?(marker)]).to eql [FrozenError, false]
    end
  end

  context 'with a core generator' do
    let(:generator) { core }

    it_behaves_like 'redacted diagnostics', '#<PoolOfEntropy::CorePRNG state=[REDACTED]>'
  end

  context 'with a wrapper and queued modifiers' do
    let(:generator) { pool }

    it_behaves_like 'redacted diagnostics', '#<PoolOfEntropy state=[REDACTED]>'
  end

  [
    ->(input) { described_class.new(input) },
    ->(input) { described_class.new(seeds: input) },
    ->(input) { described_class.new(size: input) },
    ->(input) { PoolOfEntropy::CorePRNG.new(input) },
    ->(input) { PoolOfEntropy::CorePRNG.new(1, input) },
    ->(input) { PoolOfEntropy::CorePRNG.new(1, 'x' * 64, input) }
  ].each_with_index do |construct, index|
    context "with malformed constructor input #{index}" do
      it 'does not echo a supplied String in errors or their causes' do
        error = captured_error { construct.call(marker.freeze) }
        expect([error.class, error.full_message.include?(marker), error.cause]).to match(
          [satisfy { |type| [TypeError, ArgumentError].include?(type) }, false, nil]
        )
      end

      it 'does not inspect a supplied container' do
        input = index == 1 ? { private: marker } : [marker]
        allow(input).to receive(:inspect).and_raise('Input must not be inspected')
        expect { construct.call(input) }.to raise_error(TypeError)
      end
    end
  end

  it 'accepts frozen state without a FrozenError disclosing its contents' do
    prng = PoolOfEntropy::CorePRNG.new(3, state.freeze, 1)
    expect(prng.read_hex).to eql core.read_hex
  end

  it 'retains explicit state export as an independent byte String' do
    exported = core.state
    original = [exported.dup, exported.encoding]
    exported.clear
    expect([original, core.state]).to eql [[state, Encoding::BINARY], state]
  end

  it 'round trips trusted state with modifiers and a nonzero block index' do
    pool.rand
    pool.modify_next(marker, nil, 'later')
    restored = Marshal.load(Marshal.dump(pool))
    expect(outputs_match?(pool, restored, count: 20)).to be true
  end

  it 'isolates changes to the original from its clone' do
    copy = pool.clone
    reference = pool.clone
    pool.add_to_pool('original only').clear_all_modifiers
    expect(outputs_match?(copy, reference)).to be true
  end

  it 'isolates changes to the clone from its original' do
    copy = pool.clone
    reference = pool.clone
    copy.add_to_pool('copy only').modify_next('copy modifier').modify_all('copy fixed')
    expect(outputs_match?(pool, reference)).to be true
  end

  def captured_error
    yield
  rescue StandardError => e
    e
  end
end
