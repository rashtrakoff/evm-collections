# evm-collections

Small, focused collection libraries for Solidity.

## Collections

- `TransientBytes32MapLib`: a transaction-scoped, enumerable `bytes32 => bytes32` map backed entirely by EIP-1153 transient storage.

Each call to `create()` returns a fresh isolated map. Maps disappear automatically at the end of the transaction. The zero key is supported; a zero value means “absent.”

## Install

This repository is not presented as a published package or tagged release. Pin a reviewed commit:

```sh
forge install rashtrakoff/evm-collections@<commit>
```

Then import the library (the default Foundry dependency directory is shown):

```solidity
import {
    TransientBytes32Map,
    TransientBytes32MapLib
} from "evm-collections/src/TransientBytes32MapLib.sol";

using TransientBytes32MapLib for TransientBytes32Map;

TransientBytes32Map map = TransientBytes32MapLib.create();
map.set(bytes32("answer"), bytes32(uint256(42)));
```

See [Developer integration](docs/DEVELOPERS.md) for installation variants, the full API, storage layout, and call-context caveats. See [ELI5](docs/ELI5.md) for a plain-language explanation.

## Compatibility and status

- Solidity `>=0.8.24 <0.9.0`; this repository pins `0.8.36`
- Cancun-or-later EVM, because the library uses `TSTORE` and `TLOAD`
- MIT licensed
- Unaudited; use at your own risk

The general idea was inspired by OpenMF. OpenMF is not modified or included here, and its specialized memory-backed table is not this transient-storage implementation.
