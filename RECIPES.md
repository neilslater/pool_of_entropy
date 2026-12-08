# Uses for PoolOfEntropy

## DO NOT USE FOR: Monte-Carlo Simulations

Although PoolOfEntropy can be seeded for repeatable sequences, and produces random numbers of
suitable quality, it is a lot slower than other equally good options. Use Ruby's built in
rand() or the Random class instead.

## DO NOT USE FOR: Communications Security

PoolOfEntropy is not a cryptographically secure PRNG, and is not intended to be.
Use SecureRandom for security-sensitive values. See [the caveats](CAVEATS.md) for
the distinction between influencing a game and adding cryptographic entropy.

## Dice for Play-by-Mail

This was one of the original design goals for the gem. One problem with games
played where events happen offline is that random numbers may be required when
a player is not present. By assigning an instance of PoolOfEntropy to each
player, and letting the player provide data for modifiers or the pool, it
allows the game to simulate fair dice rolls, and for the players to have influenced
those rolls in advance. In a philosophical sense you could say the players
have rolled the dice themselves. They know what they contributed, but need not
know how it will affect a roll; the result can still surprise them
([caveat](CAVEATS.md#surprise-and-personal-agency)).

To create and use a pool for a player:

    # A 4KB pool to hold the influence of Fred's contributions.

    freds_pool = PoolOfEntropy.new :size => 64

    # Add Fred's data, assuming freds_input is an Array of Strings. Ideally you
    # have at least same number of strings as :size param above. You can split
    # large files into chunks for processing e.g. images or videos

    freds_input.each do |data|
       freds_pool.add_to_pool( data )
    end

    # Save the pool for later use (example to file, but binary blob in database
    # is also fine). Keep state confidential and protect it against tampering.
    # This example assumes application-controlled, trusted storage.

    File.open( 'fred.pool', 'wb' ) { |file| file.write Marshal.dump( freds_pool ) }

    # Load only our trusted, untampered file; never player-supplied Marshal data.

    freds_pool = File.open( 'fred.pool', 'rb' ) { |file| Marshal.load( file.read ) }

    # During the game, Fred rolls a die:

    result = freds_pool.rand( 20 ) + 1

Only load trusted, untampered Marshal files: untrusted data can execute code.
See the [persistence caveat](CAVEATS.md#state-and-persistence).

The gem games_dice will accept a PoolOfEntropy object as a generator for a dice object:

    require 'games_dice'

    freds_attack = GamesDice.create '1d20 + 6', freds_pool

    freds_attack.roll
    # => 21
    freds_attack.explain_result
    # => "1d20: 15. 15 + 6 = 21"
