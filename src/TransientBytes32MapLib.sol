// SPDX-License-Identifier: MIT
pragma solidity >=0.8.24 <0.9.0;

import {
    TRANSIENT_BYTES32_MAP_COUNTER_SLOT,
    TRANSIENT_BYTES32_MAP_ID_DOMAIN,
    TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN,
    TRANSIENT_BYTES32_MAP_KEY_DOMAIN,
    TRANSIENT_BYTES32_MAP_INDEX_DOMAIN,
    TRANSIENT_BYTES32_MAP_VALUE_DOMAIN
} from "./Constants.sol";

/// @dev An opaque handle for a transient bytes32-to-bytes32 map.
type TransientBytes32Map is bytes32;

/// @title Transient bytes32 map entry
/// @notice A key-value pair returned by `TransientBytes32MapLib.entries`.
/// @author Chinmay
struct TransientBytes32MapEntry {
    /// @notice The entry key.
    bytes32 key;
    /// @notice The entry value.
    bytes32 value;
}

/// @title Transient bytes32 map library
/// @notice Provides transaction-scoped, dense, unordered bytes32-to-bytes32 maps backed entirely by transient storage.
/// @author Chinmay
/// @dev A map's slots are derived as `keccak256(domain || map || item)`. `item` is zero for length, an index for dense
///      keys, and a key for index markers and values. Index markers store `index + 1`, so zero is unambiguously absent
///      and `bytes32(0)` remains a valid key. Transient storage belongs to the current contract/delegatecall context.
library TransientBytes32MapLib {
    /// @notice Reverts when an enumeration index does not identify an entry.
    /// @param index The requested index.
    /// @param currentLength The map length at the time of the call.
    error TransientBytes32MapLib__IndexOutOfBounds(uint256 index, uint256 currentLength);

    //////////////////////////////////////////////////
    //               State Updates                  //
    //////////////////////////////////////////////////

    /// @notice Creates a fresh map handle for the current transaction.
    /// @dev Handles are derived from a domain-separated transient counter and are never reused within a transaction.
    /// @return map The fresh map handle.
    function create() internal returns (TransientBytes32Map map) {
        uint256 nextId = uint256(_tload(TRANSIENT_BYTES32_MAP_COUNTER_SLOT)) + 1;

        _tstore(TRANSIENT_BYTES32_MAP_COUNTER_SLOT, bytes32(nextId));

        map = TransientBytes32Map.wrap(_slot(TRANSIENT_BYTES32_MAP_ID_DOMAIN, bytes32(nextId), bytes32(0)));
    }

    /// @notice Inserts, overwrites, or removes a map entry.
    /// @dev A zero value removes `key`; all nonzero values are stored. New entries append to dense enumeration order.
    /// @param map The map handle.
    /// @param key The key to set, including `bytes32(0)`.
    /// @param value The value to store, or zero to remove the key.
    /// @return membershipChanged Whether the key was inserted or removed instead of merely overwritten or left absent.
    function set(TransientBytes32Map map, bytes32 key, bytes32 value) internal returns (bool membershipChanged) {
        if (value == bytes32(0)) {
            membershipChanged = remove(map, key);

            return membershipChanged;
        }

        bytes32 indexSlot = _mapSlot(TRANSIENT_BYTES32_MAP_INDEX_DOMAIN, map, key);
        uint256 indexPlusOne = uint256(_tload(indexSlot));

        if (indexPlusOne == 0) {
            uint256 currentLength = length(map);

            _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(currentLength)), key);
            _tstore(indexSlot, bytes32(currentLength + 1));
            _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_VALUE_DOMAIN, map, key), value);
            _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN, map, bytes32(0)), bytes32(currentLength + 1));

            membershipChanged = true;

            return membershipChanged;
        }

        _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_VALUE_DOMAIN, map, key), value);

        membershipChanged = false;
    }

    /// @notice Removes a map entry when it exists.
    /// @dev Removal swaps the final dense key into the removed position, then pops the final position.
    /// @param map The map handle.
    /// @param key The key to remove.
    /// @return membershipChanged Whether an existing key was removed.
    function remove(TransientBytes32Map map, bytes32 key) internal returns (bool membershipChanged) {
        bytes32 indexSlot = _mapSlot(TRANSIENT_BYTES32_MAP_INDEX_DOMAIN, map, key);
        uint256 indexPlusOne = uint256(_tload(indexSlot));

        if (indexPlusOne == 0) {
            membershipChanged = false;

            return membershipChanged;
        }

        uint256 index = indexPlusOne - 1;
        uint256 currentLength = length(map);
        uint256 lastIndex = currentLength - 1;

        if (index != lastIndex) {
            bytes32 lastKey = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(lastIndex)));

            _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(index)), lastKey);
            _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_INDEX_DOMAIN, map, lastKey), bytes32(index + 1));
        }

        _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(lastIndex)), bytes32(0));
        _tstore(indexSlot, bytes32(0));
        _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_VALUE_DOMAIN, map, key), bytes32(0));
        _tstore(_mapSlot(TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN, map, bytes32(0)), bytes32(lastIndex));

        membershipChanged = true;
    }

    //////////////////////////////////////////////////
    //                   Views                        //
    //////////////////////////////////////////////////

    /// @notice Returns the value for a key, or zero when the key is absent.
    /// @param map The map handle.
    /// @param key The key to look up.
    /// @return value The stored value, or zero when absent.
    function get(TransientBytes32Map map, bytes32 key) internal view returns (bytes32 value) {
        value = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_VALUE_DOMAIN, map, key));
    }

    /// @notice Returns whether a key exists and its value.
    /// @param map The map handle.
    /// @param key The key to look up.
    /// @return exists Whether the key is present.
    /// @return value The stored value, or zero when absent.
    function tryGet(TransientBytes32Map map, bytes32 key) internal view returns (bool exists, bytes32 value) {
        value = get(map, key);

        exists = value != bytes32(0);
    }

    /// @notice Returns whether a key exists in a map.
    /// @param map The map handle.
    /// @param key The key to check.
    /// @return exists Whether the key is present.
    function contains(TransientBytes32Map map, bytes32 key) internal view returns (bool exists) {
        exists = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_INDEX_DOMAIN, map, key)) != bytes32(0);
    }

    /// @notice Returns the number of entries in a map.
    /// @param map The map handle.
    /// @return currentLength The number of stored entries.
    function length(TransientBytes32Map map) internal view returns (uint256 currentLength) {
        currentLength = uint256(_tload(_mapSlot(TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN, map, bytes32(0))));
    }

    /// @notice Returns the key-value pair at a dense enumeration index.
    /// @param map The map handle.
    /// @param index The enumeration index.
    /// @return key The key at `index`.
    /// @return value The value for `key`.
    function at(TransientBytes32Map map, uint256 index) internal view returns (bytes32 key, bytes32 value) {
        uint256 currentLength = length(map);

        if (index >= currentLength) {
            revert TransientBytes32MapLib__IndexOutOfBounds(index, currentLength);
        }

        key = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(index)));
        value = get(map, key);
    }

    /// @notice Returns whether a dense enumeration index identifies an entry and its key-value pair.
    /// @param map The map handle.
    /// @param index The enumeration index.
    /// @return exists Whether `index` is in bounds.
    /// @return key The key at `index`, or zero when out of bounds.
    /// @return value The value for `key`, or zero when out of bounds.
    function tryAt(
        TransientBytes32Map map,
        uint256 index
    )
        internal
        view
        returns (bool exists, bytes32 key, bytes32 value)
    {
        if (index >= length(map)) {
            return (false, bytes32(0), bytes32(0));
        }

        key = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(index)));
        value = get(map, key);

        exists = true;
    }

    /// @notice Returns all key-value pairs in current dense enumeration order.
    /// @param map The map handle.
    /// @return mapEntries The map entries.
    function entries(TransientBytes32Map map) internal view returns (TransientBytes32MapEntry[] memory mapEntries) {
        uint256 currentLength = length(map);

        mapEntries = new TransientBytes32MapEntry[](currentLength);

        for (uint256 index; index < currentLength; ++index) {
            bytes32 key = _tload(_mapSlot(TRANSIENT_BYTES32_MAP_KEY_DOMAIN, map, bytes32(index)));

            mapEntries[index] = TransientBytes32MapEntry({key: key, value: get(map, key)});
        }
    }

    //////////////////////////////////////////////////
    //                  Private                       //
    //////////////////////////////////////////////////

    /// @dev Writes a transient storage value.
    /// @param slot The transient storage slot.
    /// @param value The value to write.
    function _tstore(bytes32 slot, bytes32 value) private {
        assembly ("memory-safe") {
            tstore(slot, value)
        }
    }

    //////////////////////////////////////////////////
    //                Private Views                   //
    //////////////////////////////////////////////////

    /// @dev Reads a transient storage value.
    /// @param slot The transient storage slot.
    /// @return value The loaded value.
    function _tload(bytes32 slot) private view returns (bytes32 value) {
        assembly ("memory-safe") {
            value := tload(slot)
        }
    }

    /// @dev Derives a map slot from a slot family domain, map handle, and family-specific item.
    /// @param domain The slot family domain.
    /// @param map The map handle.
    /// @param item The family-specific item.
    /// @return slot The derived transient storage slot.
    function _mapSlot(bytes32 domain, TransientBytes32Map map, bytes32 item) private pure returns (bytes32 slot) {
        slot = _slot(domain, TransientBytes32Map.unwrap(map), item);
    }

    /// @dev Returns `keccak256(domain || mapId || item)` using temporary free memory.
    /// @param domain The slot family domain.
    /// @param mapId The map identifier.
    /// @param item The family-specific item.
    /// @return slot The derived slot.
    function _slot(bytes32 domain, bytes32 mapId, bytes32 item) private pure returns (bytes32 slot) {
        assembly ("memory-safe") {
            let ptr := mload(0x40)
            mstore(ptr, domain)
            mstore(add(ptr, 0x20), mapId)
            mstore(add(ptr, 0x40), item)
            slot := keccak256(ptr, 0x60)
        }
    }
}
