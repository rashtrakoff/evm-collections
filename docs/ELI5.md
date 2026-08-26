# Transient maps, explained simply

Imagine a smart contract handling one transaction with a temporary numbered coat-check board. It can attach a 32-byte note (the value) to a 32-byte ticket (the key), find a note quickly from its ticket, and list every checked item. At the end of the transaction, the EVM wipes the entire board automatically.

That is what `TransientBytes32MapLib` provides.

## Three terms

- A **transaction** is one complete request to the blockchain. It can make many nested contract calls, but they all succeed or fail as one unit.
- **Transient storage** is EVM scratch space that lasts through that transaction and is automatically reset at its end. Unlike ordinary contract storage, it is not permanent blockchain state.
- A **map** (or hashtable) connects a key to a value so the value can be found without scanning every entry.

Both keys and values here are exactly 32 bytes. Contracts can encode IDs, hashes, addresses, counters, and other small values into that shape.

## One map, step by step

Suppose we create an empty map and make these changes:

```text
set(A, 10)       entries: [A:10]
set(B, 20)       entries: [A:10, B:20]
set(C, 30)       entries: [A:10, B:20, C:30]
set(B, 25)       entries: [A:10, B:25, C:30]
remove(B)        entries: [A:10, C:30]
set(B, 40)       entries: [A:10, C:30, B:40]
```

Inserting a new key appends it to the dense list. Updating B changes only its value and does not move it. Removing B leaves no hole. Reinserting B later treats it as new and appends it.

The list is enumerable—code can ask for its length, read an entry by index, or copy all entries—but its order is deliberately unspecified.

## Swap-and-pop removal

Keeping a list tightly packed makes enumeration simple. But shifting every later item left after a removal would take more work as the list grows. Instead, the map uses **swap-and-pop**:

```text
Before removing B:
index       0       1       2       3
entry       A       B       C       D

Move final entry D into B's position, then shorten the list:
index       0       1       2
entry       A       D       C
```

The map also updates its hidden note saying “D is now at index 1.” Removal therefore takes a bounded amount of work rather than work proportional to the list length. The tradeoff is that removal can change order.

## The hidden hashtable bookkeeping

For each map, the library maintains four conceptual kinds of scratch slot:

- one length;
- a dense `index -> key` list for enumeration;
- a `key -> index + 1` lookup for membership and removal;
- a `key -> value` lookup for reads.

The stored reverse index is one greater than the real index. That makes zero mean “not present,” while real index zero can still be represented as one.

The slots are computed by hashing three 32-byte pieces: a label for the slot family, the map's fresh ID, and the relevant key or index. Separate labels keep the length, keys, indices, and values in separate families. Hashing provides practical collision resistance; it is not a promise that collisions are mathematically impossible.

## Fresh maps, not named global maps

Each `create()` increments a transaction-local counter and hashes it with a separate ID label to make a fresh opaque handle. Calling `create()` twice gives two isolated maps, even if they use identical keys. There is no shared map found by choosing a public name.

The handle tells the library which hashed slots to use. It is not a password. In particular, code run through `delegatecall` shares the caller's storage context and can see or change the caller's transient map. Do not treat possession of a handle as a security boundary.

An ordinary call to a different contract address is different: that callee has its own transient-storage context, so passing it the same handle does not reveal the caller's entries. An external self-call still uses the same contract address and sees the same transient state. When the whole transaction ends, every one of these transient slots resets; no `clear()` call is needed.

## Zero is special—only on the value side

`bytes32(0)` is a perfectly valid **key**:

```text
set(0, 99)     key zero is present, with value 99
```

But zero cannot be a stored **value**:

```text
set(A, 0)      means remove A
```

This lets a simple read return zero for “not found.” When a caller wants an explicit answer, `tryGet` returns both an `exists` flag and the value.

## Why this design

- **Transient rather than permanent:** the intended data is working state for one transaction, so automatic cleanup matches its lifetime and avoids an explicit clear operation.
- **Fresh IDs:** unrelated users of the library can create isolated temporary maps without coordinating names.
- **Dense enumeration:** every live item can be listed without holes.
- **Swap-and-pop:** removal remains O(1), at the cost of stable ordering.
- **Zero means absent:** membership and read semantics stay simple, at the cost of not storing zero values.
- **Readable implementation:** the source uses straightforward Solidity plus small memory-safe assembly helpers for `TLOAD`, `TSTORE`, and hashing, rather than aggressive gas tricks.

The library requires Solidity `>=0.8.24 <0.9.0` and a Cancun-or-later EVM. The repository currently pins Solidity 0.8.36. It is MIT licensed and unaudited.

OpenMF inspired the general idea, but OpenMF is not changed or included here. Its specialized table is backed by memory; this library's map is backed entirely by transient storage.
