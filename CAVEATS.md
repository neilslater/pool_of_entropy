# Influence, randomness, and the limits of the dice analogy

PoolOfEntropy is not a cryptographically secure PRNG, and is not intended to be
one. It uses hashing and state mixing, which gives it a loose resemblance to some
cryptographic generators, but that resemblance does not establish their security
properties. Use Ruby's SecureRandom for session tokens, secrets, and other
security-sensitive values.

## Surprise and personal agency

For the intended game use, a player can know exactly what data they supplied
without knowing how it will affect the next roll. That can be enough for the
result to be unpredictable *to that player in ordinary play*. They influence the
outcome without choosing it, much as they choose how to throw a die without
choosing which face lands uppermost.

This is a useful, arguably philosophical model of rolling your own fair die.
It describes an experience of surprise and agency. It does not by itself prove
that every result has equal probability, or that someone deliberately studying,
replaying, or searching inputs cannot predict or select a result. The gaming
analogy assumes ordinary participation, not resistance to an attacker.

## Influence, state, and entropy

**Influence** is a useful name for what a player's inputs contribute. A name,
photograph, or favourite phrase can change the sequence and make it personal.
The pool technically holds **state**: bytes representing its starting point and
the effects of updates. It does not store a countable quantity of influence or
retain the original inputs as a collection.

Cryptographic **entropy** concerns uncertainty about values given what an
observer knows. Supplying values already known to that observer does not add
meaningful entropy in this sense. Hashing known input does not make it secret
or create fresh randomness, even if the person supplying it has no idea which
dice result it will produce. Influence remains useful without that claim.

By default, the generator obtains its initial state from SecureRandom. With
`blank: true`, it starts from zeroes. Repeating the same operations and inputs
from the same state reproduces the same results. Default seeding does not make
this construction a cryptographically secure generator.

## Pool size and statistical quality

Pool size is state capacity: between 1 and 256 blocks of 64 bytes. A 4KB pool is
not evidence of 32768 bits of entropy or a particular security level. Its size
also does not establish how many d20 results an observer would need to recover
state. There is no supported guarantee of 6500 unpredictable rolls, or any other
such count, from this construction.

The generator is designed to produce statistically even dice-like results.
Statistical quality, a player's surprise, and cryptographic security are separate
properties. No finite statistical test proves all three.

The [Dieharder report](DIEHARDER_TEST.md) records one run in May 2014, not a test of
today's implementation. It reported no WEAK results. The expected frequency of
WEAK results depends on thresholds, test counts, and dependencies between tests;
there is no universal probability of a clean pass. Repeated failures merit
investigation, while a pass is not a security assurance.

## State and persistence

Anyone with the generator's state and subsequent inputs can replay its output.
The core `state` accessor and Marshal persistence deliberately export that state.
Redacted inspection reduces accidental disclosure in diagnostics; it provides
neither access control nor protection against access to process memory. Exceptions
raised by caller-defined conversion methods remain the caller's responsibility.

Keep saved state private if players should not be able to replay future rolls.
Also load Marshal data only from application-controlled storage trusted against
tampering. These are separate requirements: encryption alone does not establish
that deserialization is safe. `Marshal.load` can execute code when given
untrusted data; see [Ruby's Marshal security guidance](https://docs.ruby-lang.org/en/3.3/Marshal.html#module-Marshal-label-Security+considerations).
The [persistence recipe](RECIPES.md) assumes trusted storage and does not supply
encryption or a secure storage format.
