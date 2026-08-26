# Developer integration

`TransientBytes32MapLib` provides fresh, transaction-scoped, enumerable `bytes32 => bytes32` maps. Every backing word uses EIP-1153 transient storage: it persists across calls in the same transient-storage context during one transaction and is discarded when that transaction ends.

The library is unaudited. Review it for your application before production use.

## Requirements

- Solidity `>=0.8.24 <0.9.0`. This repository pins `solc 0.8.36` in `foundry.toml`.
- A Cancun-or-later EVM, for `TSTORE` and `TLOAD`.
- Foundry for the installation and test commands below.

## Installation

No package publication or release tag is declared in this repository. Pin a commit you have reviewed instead of following a moving branch.

### Foundry Git dependency

```sh
forge install rashtrakoff/evm-collections@<commit>
```

Foundry normally creates an `evm-collections/` remapping for the checkout under `lib/`. If your project manages remappings manually, add:

```text
evm-collections/=lib/evm-collections/
```

### Soldeer Git dependency

Use Soldeer's Git dependency form and replace `<commit>` with the full reviewed revision:

```sh
forge soldeer install evm-collections~1.0.0 \
  --git https://github.com/rashtrakoff/evm-collections.git \
  --rev <commit>
```

The `1.0.0` portion is the local dependency version required by Soldeer's dependency key; it does not assert that this repository has published a `1.0.0` release. To use the stable import below regardless of whether your Soldeer settings put the version in generated remapping names, add:

```text
evm-collections/=dependencies/evm-collections-1.0.0/
```

## Minimal integration

```solidity
// SPDX-License-Identifier: MIT
pragma solidity >=0.8.24 <0.9.0;

import {
    TransientBytes32Map,
    TransientBytes32MapEntry,
    TransientBytes32MapLib
} from "evm-collections/src/TransientBytes32MapLib.sol";

using TransientBytes32MapLib for TransientBytes32Map;

contract BatchExample {
    function count(bytes32[] calldata keys) external returns (TransientBytes32MapEntry[] memory result) {
        TransientBytes32Map map = TransientBytes32MapLib.create();

        for (uint256 i; i < keys.length; ++i) {
            bytes32 key = keys[i];
            map.set(key, bytes32(uint256(map.get(key)) + 1));
        }

        result = map.entries();
    }
}
```

`create()` is called through the library because it has no map receiver. The other functions can use method syntax after the file-level `using` declaration.

## API

All functions are `internal`; integrating them embeds library code in the consuming contract.

| Signature | Behavior |
| --- | --- |
| `create() returns (TransientBytes32Map map)` | Returns a fresh handle, isolated from every other map created in the same transient context and transaction. There are no named global maps. |
| `set(TransientBytes32Map map, bytes32 key, bytes32 value) returns (bool membershipChanged)` | Nonzero value: inserts and returns `true`, or overwrites and returns `false`. Zero value: removes and returns whether the key existed. |
| `remove(TransientBytes32Map map, bytes32 key) returns (bool membershipChanged)` | Removes an existing key and returns `true`; absent key is an unchanged `false`. |
| `get(TransientBytes32Map map, bytes32 key) view returns (bytes32 value)` | Stored value, or zero if absent. Does not revert for absence. |
| `tryGet(TransientBytes32Map map, bytes32 key) view returns (bool exists, bytes32 value)` | Present key gives `(true, value)`; absence gives `(false, 0)`. |
| `contains(TransientBytes32Map map, bytes32 key) view returns (bool exists)` | Whether the key is present. |
| `length(TransientBytes32Map map) view returns (uint256 currentLength)` | Current entry count. |
| `at(TransientBytes32Map map, uint256 index) view returns (bytes32 key, bytes32 value)` | Dense indexed entry. Reverts with `TransientBytes32MapLib__IndexOutOfBounds(index, currentLength)` when `index >= length()`. |
| `tryAt(TransientBytes32Map map, uint256 index) view returns (bool exists, bytes32 key, bytes32 value)` | Dense indexed entry as `(true, key, value)`; out of bounds returns `(false, 0, 0)`. |
| `entries(TransientBytes32Map map) view returns (TransientBytes32MapEntry[] memory mapEntries)` | Copies all current pairs to memory in current dense order. Empty map returns an empty array. |

`bytes32(0)` is a valid key. It is not a storable value: `set(map, key, bytes32(0))` means remove. Consequently `get()` can use zero as its absence result, and `tryGet()` reports existence by testing the loaded value for nonzero.

### Enumeration and removal

Entries are dense but unordered. New keys append. Overwriting a value retains its position. Removal uses swap-and-pop in constant time, so it can move the final key into the removed key's index. Reinserting a removed key appends it.

```solidity
map.set(bytes32("A"), bytes32(uint256(1)));
map.set(bytes32("B"), bytes32(uint256(2)));
map.set(bytes32("C"), bytes32(uint256(3)));
map.remove(bytes32("B"));

// Current order is A, C: C was moved from the final slot into B's slot.
(bytes32 key0, bytes32 value0) = map.at(0);
(bytes32 key1, bytes32 value1) = map.at(1);
TransientBytes32MapEntry[] memory all = map.entries();
```

Do not use enumeration order as a stable or sorted property.

## Transient call context and security

Transient storage belongs to an execution context, not to the opaque handle alone:

```solidity
TransientBytes32Map map = TransientBytes32MapLib.create();
map.set(KEY, VALUE);

// An external self-call to address(this) sees this contract's transient state.
(bool selfExists, bytes32 selfValue) = this.read(map, KEY);

// An ordinary CALL to a different contract reads that callee's separate
// transient storage and therefore does not see this entry.
(bool remoteExists,) = other.read(map, KEY);

// Code reached with DELEGATECALL executes in the caller's storage context and
// can see or mutate the caller's map when given (or able to reproduce) its handle.
```

The tests cover all three cases. A handle is an addressing value, not a capability or security boundary. Do not pass it to untrusted delegatecalled code and assume the map is protected; delegatecalled code already runs in your contract's context and can access transient slots. Ordinary calls to another address are isolated by address context even if the same handle bytes are passed.

State remains available through nested calls that return to the same context, but every transient slot is reset automatically at transaction end. There is intentionally no explicit whole-map `clear()` API. Create another fresh map when a new empty working set is needed within the transaction.

## Slot derivation and invariants

`Constants.sol` defines six domains as hashes of distinct `evm-collections.TransientBytes32MapLib.*` labels. The allocation counter is stored directly at:

```text
keccak256("evm-collections.TransientBytes32MapLib.counter")
```

`create()` transient-loads that counter, increments and transient-stores it, then returns this opaque map ID:

```text
map = keccak256(ID_DOMAIN || bytes32(counter) || bytes32(0))
```

Within a map, every family slot is:

```text
keccak256(domain || bytes32(map) || item)
```

where concatenation consists of three full 32-byte words. The families and items are:

| Family | `item` | Stored word |
| --- | --- | --- |
| length | `bytes32(0)` | Number of live entries |
| key | `bytes32(index)` | Key at dense enumeration index |
| index | `key` | Dense index plus one; zero means absent |
| value | `key` | Nonzero value; zero means absent |

The distinct domains separate the counter, IDs, lengths, dense keys, reverse indices, and values. The incrementing transaction-local counter gives each `create()` a different input; hashing the domain, map ID, and item makes accidental overlap computationally resistant. This is collision resistance, not a claim of mathematical impossibility.

Review invariants:

- `length` equals the number of live keys and occupied dense key positions.
- For every live key at dense index `i`, `index[key] == i + 1` and `value[key] != 0`.
- `index[key] == 0` and `value[key] == 0` for absent keys.
- Live indices are exactly `[0, length)` with no holes.
- Removing index `i < length - 1` copies the final key to `i`, updates that key's reverse index, clears the old final key slot and removed key's index/value, then decrements length.

## Complexity and operation shape

No verified gas measurements are included in the repository. Qualitatively:

- `create`, `set`, `remove`, `get`, `tryGet`, `contains`, `length`, `at`, and `tryAt` use a bounded number of hashes and transient loads/stores: O(1).
- New insertion touches the dense-key, reverse-index, value, and length families. An overwrite only updates the value. Removal updates more slots when it must move the final key.
- `entries()` is O(n) and allocates an `n`-element memory array; repeated `at()` calls are also O(n) overall for a complete traversal.

The implementation favors straightforward Solidity and small memory-safe assembly helpers over aggressive gas optimization. Project policy may permit Solady, but this library imports and uses no Solady code.

## Tests

From the repository root, with Foundry installed:

```sh
forge build
forge test
forge test --match-path test/TransientBytes32MapLib.t.sol
```

The behavioral test outline is in `test/TransientBytes32MapLib.tree`. The repository config compiles for Cancun with Solidity 0.8.36.

## Provenance and license

OpenMF inspired the general hashtable idea. OpenMF is not modified or included, and its memory-backed specialized table is not this fully transient implementation.

This repository is MIT licensed; see `LICENSE`.
