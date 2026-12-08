# Uses for PoolOfEntropy

## DO NOT USE FOR: Monte-Carlo Simulations

Although PoolOfEntropy can be seeded for repeatable sequences, and produces random numbers of
suitable quality, it is a lot slower than other equally good options. Use Ruby's built in
rand() or the Random class instead.

## DO NOT USE FOR: Communications Security

PoolOfEntropy is an experimental game-oriented PRNG, with no established
cryptographic security guarantee. A secure hash and statistical test results do
not establish that guarantee. Use SecureRandom for security-sensitive numbers.
Access to generator state allows replay of future output.

## Dice for Play-by-Mail

This was one of the original design goals for the gem. One problem with games
played where events happen offline is that random numbers may be required when
a player is not present. By assigning an instance of PoolOfEntropy to each
player, and letting the player provide data for modifiers or the pool, it
allows the game to simulate fair dice rolls, and for the players to have influenced
those rolls in advance. In a philosophical sense you could say the players
have rolled the dice themselves.

To create and use a pool for a player:

    # A 4KB state pool for personalisation. This describes storage capacity,
    # not measured entropy, a security level, or a guaranteed number of
    # unpredictable d20 rolls.

    freds_entropy = PoolOfEntropy.new :size => 64

    # Add Fred's data, assuming freds_input is an Array of Strings. Ideally you
    # have at least same number of strings as :size param above. You can split
    # large files into chunks for processing e.g. images or videos

    freds_input.each do |data|
       freds_entropy.add_to_pool( data )
    end

    # Save the pool for later use (example to file, but binary blob in database
    # is also fine). Keep state confidential and protect it against tampering.
    # This example assumes application-controlled, trusted storage.

    File.open( 'fred.pool', 'wb' ) { |file| file.write Marshal.dump( freds_entropy ) }

    # Load only our trusted, untampered file; never player-supplied Marshal data.

    freds_entropy = File.open( 'fred.pool', 'rb' ) { |file| Marshal.load( file.read ) }

    # During the game, Fred rolls a die:

    result = freds_entropy.rand( 20 ) + 1

`Marshal.load` can execute code when given untrusted data. The file must remain
application-controlled and trusted against tampering before loading it; see
[Ruby's Marshal security guidance](https://docs.ruby-lang.org/en/3.3/Marshal.html#module-Marshal-label-Security+considerations).
Keeping stored state confidential and trusting its deserialization are separate
requirements. Encryption alone does not establish that a file is safe to load.
This recipe does not provide encryption or a secure storage format.

The gem games_dice will accept a PoolOfEntropy object as a generator for a dice object:

    require 'games_dice'

    freds_attack = GamesDice.create '1d20 + 6', freds_entropy

    freds_attack.roll
    # => 21
    freds_attack.explain_result
    # => "1d20: 15. 15 + 6 = 21"
