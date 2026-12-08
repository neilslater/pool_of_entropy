# frozen_string_literal: true

require 'pool_of_entropy/version'
require 'pool_of_entropy/core_prng'

# This game-oriented PRNG lets players influence their rolls with personal data.
# It is not intended to be cryptographically secure; use SecureRandom for secrets.
# See {file:CAVEATS.md} for the limits of the dice analogy.
#
# An object of the class has an internal state for generating numbers, plus
# holds processed user data for "mixing" into the output.
#
# @example Using default internal state, initialised using SecureRandom.random_bytes
#  prng = PoolOfEntropy.new
#  prng.rand( 20 )
#  # E.g. => 12
#
# @example A customised PRNG, seeded with some user data, using image bytes from a hypothetical webcam
#  prng = PoolOfEntropy.new :size => 4, :blank => true, :seeds => [ 'My Name' ]
#  loop do
#    prng.add_to_pool( Webcam.image_bytes ) # Hypothetical interface returning a String
#    prng.rand( 20 )
#    # E.g. => 12
#    sleep 5
#  end
class PoolOfEntropy
  # Creates a new random number source. All parameters are optional.
  # @param [Hash] options
  # @option options [#to_int,String] :size number of 64-byte blocks, converted with Integer and validated
  #   in 1..256 before allocation; defaults to 1 (also for nil or false)
  # @option options [Boolean] :blank, if true then initial state is all zeroes, otherwise use SecureRandom
  # @option options [Array<#to_s,nil>] :seeds, if provided these are sent to #add_to_pool during initialize
  # @return [PoolOfEntropy]
  # @raise [TypeError] if options is not a Hash, seeds is not an Array, or size cannot be converted
  # @raise [ArgumentError] if size cannot be converted or is outside 1..256
  def initialize(options = {})
    raise TypeError, 'Expected an options Hash' unless options.is_a? Hash

    size = size_from_options(options)

    initial_state = state_from_options(options, size)

    @core_prng = CorePRNG.new(size, initial_state)

    seed_from_options(options)

    @next_modifier_queue = []
    @fixed_modifier = nil
  end

  # Diagnostic representation omitting state, seeds, and modifiers.
  # @return [String] redacted representation
  def inspect
    '#<PoolOfEntropy state=[REDACTED]>'
  end

  # Cloning creates a deep copy with identical PRNG state and modifiers
  # @return [PoolOfEntropy]
  def clone
    copy = super
    copy.instance_variable_set(:@core_prng, @core_prng.clone)
    copy.instance_variable_set(:@fixed_modifier, @fixed_modifier.clone) if @fixed_modifier
    copy.instance_variable_set(:@next_modifier_queue, @next_modifier_queue.map(&:clone))
    copy
  end

  # Generates a number from current pool state, including zero, one, or
  # two modifiers that are in effect.
  # Non-range arguments use to_i.abs; zero requests a Float.
  # @param [#to_i,Range] max numeric bound or inclusive integer range
  # @return [Float,Integer,nil] type depends on max; nil for descending ranges
  def rand(max = 0)
    return rand_from_range(max) if max.is_a? Range

    effective_max = max.to_i.abs
    if effective_max.zero?
      generate_float
    else
      generate_integer(effective_max)
    end
  end

  # Stores the hash of one or more string modifiers that will be used
  # just once each to modify results of calls to #rand. Temporary "next"
  # modifiers and the "all" modifier are combined if both are in effect.
  # Modifiers change the end result of a call to #rand(), but do *not*
  # affect the internal state of the data pool used by the generator.
  # Non-nil inputs are converted with to_s and hashed as bytes without transcoding.
  # If any conversion or validation fails, the entire queue is unchanged.
  # @param [Array<#to_s,nil>] modifiers Nil inserts one unmodified turn into the queue
  # @return [PoolOfEntropy] self
  # @raise [TypeError] if a non-nil modifier's to_s does not return a String
  def modify_next(*modifiers)
    digests = modifiers.map { |modifier| modifier_digest(modifier) }
    @next_modifier_queue.concat(digests)
    self
  end

  # Stores the hash of a single string modifier that will be used
  # to modify results of calls to #rand, until this modifier is
  # reset. Temporary "next" modifiers and the "all" modifier are
  # combined if both are in effect.  Modifiers change the end result
  # of a call to #rand(), but do *not*
  # affect the internal state of the data pool used by the generator.
  # Non-nil input is converted with to_s and hashed as bytes without transcoding.
  # Conversion or validation failure leaves the existing modifier unchanged.
  # @param [#to_s,nil] modifier Nil clears the fixed modifier
  # @return [PoolOfEntropy] self
  # @raise [TypeError] if a non-nil modifier's to_s does not return a String
  def modify_all(modifier)
    @fixed_modifier = modifier_digest(modifier)
    self
  end

  # Changes the internal state of the data pool used by the generator,
  # by "mixing in" user-supplied data. This affects all future values
  # from #rand() and cannot be undone.
  # Input is converted with to_s and mixed as bytes without transcoding or changing
  # the caller's string. Conversion and validation finish before changing state.
  # @param [#to_s,nil] data Nil is equivalent to an empty string and still changes state
  # @return [PoolOfEntropy] self
  # @raise [TypeError] if data.to_s does not return a String
  def add_to_pool(data)
    @core_prng.update(data)
    self
  end

  # Empties the "next" modifier queue and clears the "all" modifier.
  # @return [PoolOfEntropy] self
  def clear_all_modifiers
    @next_modifier_queue = []
    @fixed_modifier = nil
    self
  end

  private

  def modifier_digest(modifier)
    Digest::SHA512.digest(modifier.to_s) unless modifier.nil?
  end

  def rand_from_range(range)
    bottom = range.first
    top = range.last
    return nil if top < bottom

    bottom + generate_integer(top - bottom + 1)
  end

  def use_adjustments
    [@fixed_modifier, @next_modifier_queue.shift].compact
  end

  def generate_float
    @core_prng.read_float(*use_adjustments)
  end

  def generate_integer(max)
    @core_prng.generate_integer(max, *use_adjustments)
  end

  def state_from_options(options, size)
    if options[:blank]
      "\x0" * size * 64
    else
      SecureRandom.random_bytes(size * 64)
    end
  end

  def size_from_options(options)
    size = 1
    if options[:size]
      size = Integer(options[:size])
      raise ArgumentError, 'Size of pool must be in Range 1..256' if size < 1 || size > 256
    end
    size
  rescue TypeError, ArgumentError => e
    raise e.class, 'Expected a pool size convertible to Integer in 1..256', cause: nil
  end

  def seed_from_options(options)
    return unless options[:seeds]
    raise TypeError, 'Expected value for :seeds to be an Array' unless options[:seeds].is_a? Array

    options[:seeds].each do |seed|
      add_to_pool(seed)
    end
  end
end
