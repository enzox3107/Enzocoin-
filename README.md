# EnzoCoin (ENZO)

An ERC-20 token built with Foundry and OpenZeppelin v5.6.1, with restricted
minting and a fixed supply cap. Built as a hands-on learning project to
understand the ERC-20 standard, OpenZeppelin v5 patterns, and the most common
security pitfalls when issuing a fungible token.

- **Token name:** EnzoCoin
- **Symbol:** ENZO
- **Decimals:** 18
- **Initial supply:** 1,000 ENZO minted to the deployer
- **Max supply:** 10,000 ENZO (enforced on-chain)

## Security improvements over a basic ERC-20

A "basic" ERC-20 — the kind you'll find in introductory tutorials — typically
ships with a publicly callable `mint`, no supply cap, and `require` strings
for failures. Each of those is a real-world footgun. EnzoCoin tightens them:

### 1. `onlyOwner` mint

`mint(address to, uint256 amount)` is restricted to the contract owner via
OpenZeppelin's `Ownable.onlyOwner` modifier.

- **Why:** A public `mint` lets anyone inflate the supply without limit, which
  drives the token's value to zero immediately. Restricting to the owner does
  not eliminate trust assumptions — it concentrates them in a single key —
  but it preserves a credible issuance curve. The owner key itself becomes
  the security boundary; production deployments would typically transfer
  ownership to a multisig or timelock, or renounce ownership once issuance
  is complete.

### 2. Hard-coded supply cap

`MAX_SUPPLY` is a `constant` set to 10,000 ENZO. `mint` reverts if executing
the call would push `totalSupply()` above the cap.

- **Why:** Even with `onlyOwner`, a compromised owner key could dilute holders
  indefinitely. A hard cap bounds the worst case at the protocol level — even
  if the key is stolen, the attacker cannot mint past 10,000 ENZO. It also
  makes the token's monetary policy explicit and auditable on-chain, which
  exchanges and wallets can rely on without reading the source.

### 3. Typed custom errors with context

Reverts use Solidity custom errors, not `require(condition, "message")`:

```solidity
error EnzoCoinSupplyCapExceeded(uint256 cap, uint256 attemptedSupply);
```

- **Why:** `require` strings are stored in the contract bytecode and are
  expensive to revert with — gas cost scales with the message length. Custom
  errors revert with a 4-byte selector plus ABI-encoded parameters, which is
  cheaper and surfaces structured debugging info in transaction traces (you
  see the exact cap and the exact attempted supply, not just "exceeds cap").
  This matches the convention OpenZeppelin v5 adopted across its own
  contracts via [EIP-6093](https://eips.ethereum.org/EIPS/eip-6093).

## Test coverage

22 tests, all passing. They cover both the custom behavior and a regression
net for the inherited OpenZeppelin behavior, so that any future override
that breaks the standard semantics is caught immediately.

| Category | Tests |
|---|---|
| Constructor (name, symbol, decimals, supply, owner) | 6 |
| `mint` (happy path, events, onlyOwner, zero address, cap) | 7 |
| `transfer` (happy path, insufficient balance, zero address) | 3 |
| `approve` (set, overwrite, event) | 3 |
| `transferFrom` (happy path, allowance decrement, insufficient allowance) | 3 |
| **Total** | **22** |

## How to run

Requirements: [Foundry](https://book.getfoundry.sh/getting-started/installation)
(`forge` 1.7+ recommended).

```shell
# Pull OpenZeppelin and forge-std into lib/
forge install

# Compile the contracts
forge build

# Run the test suite with stack traces
forge test -vv
```

For deeper traces while debugging a failing test, use `-vvv` or `-vvvv`.

## Project layout

```
src/EnzoCoin.sol          # The token contract
test/EnzoCoin.t.sol       # Foundry test suite
lib/openzeppelin-contracts # Pinned OZ Contracts v5.6.1 (git submodule)
lib/forge-std             # Foundry test helpers (git submodule)
CLAUDE.md                 # Working rules used while building this contract
foundry.toml              # Foundry configuration
```

## Disclaimer

This is a learning project, not production-ready code. The contract has not
been audited, no deployment scripts are included, and the owner key remains a
single point of failure (no multisig, no timelock, no renouncement flow).
Use it as a reference for studying the ERC-20 standard and OpenZeppelin v5
patterns, not as a basis for a real deployment.
