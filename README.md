# PoolOfEntropy
[![Gem Version](https://badge.fury.io/rb/pool_of_entropy.png)](http://badge.fury.io/rb/pool_of_entropy)

PoolOfEntropy is an experimental, game-oriented pseudo random number generator (PRNG) based on SHA-512,
intended to bring back the feeling of 'personal agency' that some gamers may feel when rolling
their *own* dice. An instance of the PoolOfEntropy class could be assigned to a player, or
to each die in a game, and it can be influenced (similar to throwing a die differently), or
personalised by feeding in arbitrary data (e.g. a picture of the player, a favourite saying).
It is designed to mix these influences into dice-like results.

Cryptographic security is not its purpose, and this construction has not had a
security review. The core purpose is experimenting with random number generation
and personalisation. Statistical quality does not establish unpredictability or
cryptographic security.

If you are looking for a secure PRNG in Ruby, good for generating session codes or
server-side secrets, use the standard library SecureRandom.

If you think that rolling all your dice on an anonymous server has removed a little bit of soul
from your game sessions, or if you want to generate unbiased random numbers using input from your
laptop's microphone or mobile's accelerometer as a source, then PoolOfEntropy might be for you.

## Installation

PoolOfEntropy requires Ruby 3.3 or newer.

Add this line to your application's Gemfile:

    gem 'pool_of_entropy'

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install pool_of_entropy

## Usage

### Create a new generator:

    pool = PoolOfEntropy.new

Or

    pool = PoolOfEntropy.new :size => 24

Or

    pool = PoolOfEntropy.new :size => 24, :blank => true

The :size parameter sets state capacity in multiples of 512 bits (64 bytes),
from 1 to 256 blocks. The default size of 1 is fastest. Larger pools require more
hashing work. Capacity is not a measurement of entropy or a security level.

Sizes are converted with Ruby's `Integer` conversion and then checked against
1..256 before allocating state. For example, `'2'` selects two blocks and `1.5`
selects one. An omitted, nil, or false `:size` uses the default of one block.

Setting :blank to true starts the pool with the entire pool
zero, so that repeatedly using the generator in exactly the
same way will return the same values. Known seeds and subsequent inputs also
allow deterministic replay from a known starting state. The default instead
initialises state with bytes from SecureRandom.

### Get a random number.

Not feeding the generator with any customisation
means it is completely deterministic based on current internal state. The
analogy here might be "trusting to Fate":

    pool.rand( 20 )

### Influence the next random number (but not any others).

This is analogous to
shaking or throwing dice in a certain way. Only the next result from rand()
is affected:

    pool.modify_next( 'Shake the die.' )
    pool.rand( 20 )

    # Also
    pool.modify_next( 'Shake the die.' ).rand( 20 )

    # This next result will not be influenced,
    # we re-join the deterministic sequence of the PRNG:
    pool.rand

### Influence the next three random numbers.

Data supplied to modify_next is
put in a queue, first in, first out:

    pool.modify_next( 'Shake the die lots.' )
    pool.modify_next( 'Roll the die cautiously.' )
    pool.modify_next( 'Drop the die from a great height and watch it bounce.' )

    pool.rand  # influenced by 'Shake the die lots.'
    pool.rand  # etc
    pool.rand

    pool.rand #  . . . and back to main sequence

### Influence all random numbers from this point forward.

This is analogous to
having a personal style of throwing dice, or perhaps a different environment
to throw them in.

    pool.modify_all( 'Gawds help me in my hour of need!' )

    # All these are modified in same way
    pool.rand( 20 )
    pool.rand( 20 )

    # The two modifier types "stack", and this is modified twice
    pool.modify_next( 'And I really mean it!' ).rand( 20 )

### Remove modifiers.

    # Just the "all" modifier
    pool.modify_all( nil )

    # Insert a pause into the "next" queue
    pool.modify_next( nil )

    # Re-set "next" and "all" modifiers
    pool.clear_all_modifiers

### Alter internal state of pool.

This mixes in any entropy in the supplied
data, and changes the deterministic sequence going forward. This is
analogous to long-term alterations to dice, the environment, or
person throwing the dice.

    pool.add_to_pool( 'Purple is my favourite colour.' )

Inputs can be Strings of any length, from any source. A name, photograph, or
favourite phrase can personalise a sequence while being entirely known to other
people. Hashing such data does not make it secret or create fresh entropy.
Unpredictability depends on the source and what an observer already knows.

If you care
about your own source of randomness being more "important" than
the initial state of the PRNG or its deterministic progression,
then make use of the modifiers and/or add data to the pool frequently.

### Byte inputs and conversion failures

Seeds, `add_to_pool`, and modifiers use the exact bytes of their strings.
Frozen strings, non-ASCII text in any encoding, NUL bytes, and invalid encoded
byte sequences are accepted. Strings with identical bytes give identical results
regardless of their encoding labels. No transcoding or Unicode normalization is
performed, and caller strings keep their contents, encoding, and frozen status.
Other objects are converted with `to_s`.

`add_to_pool(nil)` mixes an empty string and still advances the generator.
`modify_all(nil)` clears the fixed modifier, while `modify_next(nil)` queues one
turn without a next modifier. If input conversion or validation fails,
`add_to_pool` leaves state unchanged, `modify_all` keeps its existing modifier,
and `modify_next` appends none of the submitted batch. This guarantee covers
input failures; it does not promise rollback for arbitrary process or resource
failures.

For direct `PoolOfEntropy::CorePRNG` construction, explicit state must be a
String of exactly `64 * Integer(size)` bytes, and may be frozen. Omit the state
argument to use SecureRandom; explicit nil is invalid. The block index is
converted with `Integer` and reduced modulo the normalized size before default
entropy is requested. Both size and index must pass validation first.

Direct core read adjustments accept only Strings or nil. Nil adjustments are
ignored, and every adjustment is validated and copied as binary bytes before
the read changes state. Invalid adjustment input leaves the next output
unchanged, even when the invalid item follows valid adjustments.

### State and diagnostics

`inspect` omits state, seeds, and modifiers. This reduces accidental disclosure in
diagnostics; it is not access control or memory protection. The core `state`
accessor and Marshal persistence deliberately export sensitive state. Anyone
with the state and inputs can replay future output. Keep these exports private,
and load Marshal data only from trusted, application-controlled storage protected
against tampering; see the [persistence recipe](RECIPES.md).

## More information

 * [Rationale](RATIONALE.md)
 * [Recipes and Suggestions](RECIPES.md)
 * [Dieharder test of statistical randomness](DIEHARDER_TEST.md)

## Contributing

1. Fork it ( http://github.com/neilslater/pool_of_entropy/fork )
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create new Pull Request
