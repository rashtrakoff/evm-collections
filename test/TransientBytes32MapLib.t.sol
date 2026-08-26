// SPDX-License-Identifier: MIT
pragma solidity >=0.8.24 <0.9.0;

import {Test} from "forge-std/Test.sol";
import {
    TRANSIENT_BYTES32_MAP_COUNTER_SLOT,
    TRANSIENT_BYTES32_MAP_ID_DOMAIN,
    TRANSIENT_BYTES32_MAP_INDEX_DOMAIN,
    TRANSIENT_BYTES32_MAP_KEY_DOMAIN,
    TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN,
    TRANSIENT_BYTES32_MAP_VALUE_DOMAIN
} from "../src/Constants.sol";
import {
    TransientBytes32Map,
    TransientBytes32MapEntry,
    TransientBytes32MapLib
} from "../src/TransientBytes32MapLib.sol";

using TransientBytes32MapLib for TransientBytes32Map;

/// @title Transient bytes32 map test harness
/// @notice Exposes the library's internal functions to the Foundry test contract.
/// @author Chinmay
contract TransientBytes32MapHarness {
    /// @notice Creates a map for this harness address.
    /// @return map The fresh map handle.
    function createMap() external returns (TransientBytes32Map map) {
        map = TransientBytes32MapLib.create();
    }

    /// @notice Sets one map entry.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @param value The entry value.
    /// @return membershipChanged Whether membership changed.
    function setEntry(
        TransientBytes32Map map,
        bytes32 key,
        bytes32 value
    ) external returns (bool membershipChanged) {
        membershipChanged = map.set(key, value);
    }

    /// @notice Removes one map entry.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return membershipChanged Whether membership changed.
    function removeEntry(TransientBytes32Map map, bytes32 key) external returns (bool membershipChanged) {
        membershipChanged = map.remove(key);
    }

    /// @notice Reads a map entry.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return value The stored value or zero.
    function getEntry(TransientBytes32Map map, bytes32 key) external view returns (bytes32 value) {
        value = map.get(key);
    }

    /// @notice Reads map membership and value.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key has a nonzero stored value.
    /// @return value The stored value or zero.
    function tryGetEntry(
        TransientBytes32Map map,
        bytes32 key
    ) external view returns (bool exists, bytes32 value) {
        (exists, value) = map.tryGet(key);
    }

    /// @notice Reads indexed membership and the map length.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key is present.
    /// @return currentLength The map length.
    function containsEntry(
        TransientBytes32Map map,
        bytes32 key
    ) external view returns (bool exists, uint256 currentLength) {
        exists = map.contains(key);
        currentLength = map.length();
    }

    /// @notice Reads only map membership.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key is present.
    function containsOnly(TransientBytes32Map map, bytes32 key) external view returns (bool exists) {
        exists = map.contains(key);
    }

    /// @notice Reads only the map length.
    /// @param map The map handle.
    /// @return currentLength The number of stored entries.
    function lengthOf(TransientBytes32Map map) external view returns (uint256 currentLength) {
        currentLength = map.length();
    }

    /// @notice Reads an entry at a dense index.
    /// @param map The map handle.
    /// @param index The dense index.
    /// @return key The entry key.
    /// @return value The entry value.
    function atEntry(
        TransientBytes32Map map,
        uint256 index
    ) external view returns (bytes32 key, bytes32 value) {
        (key, value) = map.at(index);
    }

    /// @notice Tries to read an entry at a dense index.
    /// @param map The map handle.
    /// @param index The dense index.
    /// @return exists Whether the index is in bounds.
    /// @return key The entry key or zero.
    /// @return value The entry value or zero.
    function tryAtEntry(
        TransientBytes32Map map,
        uint256 index
    ) external view returns (bool exists, bytes32 key, bytes32 value) {
        (exists, key, value) = map.tryAt(index);
    }

    /// @notice Returns all current map entries.
    /// @param map The map handle.
    /// @return mapEntries The dense map entries.
    function entriesOf(TransientBytes32Map map) external view returns (TransientBytes32MapEntry[] memory mapEntries) {
        mapEntries = map.entries();
    }

    /// @notice Creates, writes, and reads through an external self-call.
    /// @param key The entry key.
    /// @param value The entry value.
    /// @return exists Whether the self-call found the key.
    /// @return actualValue The value found by the self-call.
    /// @return currentLength The map length after the write.
    function createSetAndReadThroughSelf(
        bytes32 key,
        bytes32 value
    ) external returns (bool exists, bytes32 actualValue, uint256 currentLength) {
        TransientBytes32Map map = TransientBytes32MapLib.create();
        map.set(key, value);

        (exists, actualValue) = this.readEntry(map, key);
        currentLength = map.length();
    }

    /// @notice Reads a map entry through an external call to this contract.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key has a nonzero stored value.
    /// @return value The stored value or zero.
    function readEntry(
        TransientBytes32Map map,
        bytes32 key
    ) external view returns (bool exists, bytes32 value) {
        (exists, value) = map.tryGet(key);
    }

    /// @notice Creates and writes a map, then reads it through another contract.
    /// @param reader The ordinary-call reader.
    /// @param key The entry key.
    /// @param value The entry value.
    /// @return remoteExists Whether the other contract found the key.
    /// @return remoteValue The value observed by the other contract.
    /// @return localExists Whether this contract still finds the key.
    function createSetAndReadThroughOrdinaryCall(
        TransientBytes32MapReader reader,
        bytes32 key,
        bytes32 value
    ) external returns (bool remoteExists, bytes32 remoteValue, bool localExists) {
        TransientBytes32Map map = TransientBytes32MapLib.create();
        map.set(key, value);

        (remoteExists, remoteValue) = reader.readEntry(map, key);
        localExists = map.contains(key);
    }

    /// @notice Creates and writes a map, then reads it through delegatecall.
    /// @param reader The delegatecall reader.
    /// @param key The entry key.
    /// @param value The entry value.
    /// @return delegateExists Whether the delegatecall found the key.
    /// @return delegateValue The value observed by the delegatecall.
    /// @return delegateLength The length observed by the delegatecall.
    function createSetAndReadThroughDelegateCall(
        TransientBytes32MapDelegateReader reader,
        bytes32 key,
        bytes32 value
    ) external returns (bool delegateExists, bytes32 delegateValue, uint256 delegateLength) {
        TransientBytes32Map map = TransientBytes32MapLib.create();
        map.set(key, value);

        (bool success, bytes memory returndata) = address(reader).delegatecall(
            abi.encodeWithSelector(TransientBytes32MapDelegateReader.readEntry.selector, map, key)
        );
        require(success);

        (delegateExists, delegateValue, delegateLength) = abi.decode(returndata, (bool, bytes32, uint256));
    }
}

/// @title Transient bytes32 map ordinary-call reader
/// @notice Reads transient state owned by its own contract address.
/// @author Chinmay
contract TransientBytes32MapReader {
    /// @notice Reads a map from this contract's transient context.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key is present.
    /// @return value The stored value or zero.
    function readEntry(
        TransientBytes32Map map,
        bytes32 key
    ) external view returns (bool exists, bytes32 value) {
        (exists, value) = map.tryGet(key);
    }
}

/// @title Transient bytes32 map delegatecall reader
/// @notice Reads transient state in the caller's execution context.
/// @author Chinmay
contract TransientBytes32MapDelegateReader {
    /// @notice Reads a map from the delegatecall execution context.
    /// @param map The map handle.
    /// @param key The entry key.
    /// @return exists Whether the key is present.
    /// @return value The stored value or zero.
    /// @return currentLength The map length.
    function readEntry(
        TransientBytes32Map map,
        bytes32 key
    ) external view returns (bool exists, bytes32 value, uint256 currentLength) {
        (exists, value) = map.tryGet(key);
        currentLength = map.length();
    }
}

/// @title Transient bytes32 map transaction seed
/// @notice Seeds transient state during setup so a later test call can verify reset.
/// @author Chinmay
contract TransientBytes32MapTransactionSeed {
    TransientBytes32Map private seededMap;
    bytes32 private seededKey;

    /// @notice Creates transient state that must not survive this transaction.
    /// @param key The seeded key.
    /// @param value The seeded value.
    constructor(bytes32 key, bytes32 value) {
        seededMap = TransientBytes32MapLib.create();
        seededMap.set(key, value);
        seededKey = key;
    }

    /// @notice Checks whether constructor state is still present.
    /// @return exists Whether the seeded key is present.
    /// @return value The seeded value or zero.
    /// @return currentLength The map length.
    function seededState() external view returns (bool exists, bytes32 value, uint256 currentLength) {
        exists = seededMap.contains(seededKey);
        value = seededMap.get(seededKey);
        currentLength = seededMap.length();
    }
}

/// @title Transient bytes32 map unit tests
/// @notice Exercises the complete public behavior of TransientBytes32MapLib.
/// @author Chinmay
contract TransientBytes32MapLibTest is Test {
    TransientBytes32MapHarness internal harness;
    TransientBytes32MapReader internal ordinaryReader;
    TransientBytes32MapDelegateReader internal delegateReader;
    TransientBytes32MapTransactionSeed internal transactionSeed;

    bytes32 internal constant KEY_A = bytes32(uint256(1));
    bytes32 internal constant KEY_B = bytes32(uint256(2));
    bytes32 internal constant KEY_C = bytes32(uint256(3));
    bytes32 internal constant KEY_D = bytes32(uint256(4));
    bytes32 internal constant VALUE_A = bytes32(uint256(101));
    bytes32 internal constant VALUE_B = bytes32(uint256(102));
    bytes32 internal constant VALUE_C = bytes32(uint256(103));
    bytes32 internal constant VALUE_D = bytes32(uint256(104));

    /// @notice Deploys isolated helpers and seeds a prior transaction.
    function setUp() public {
        harness = new TransientBytes32MapHarness();
        ordinaryReader = new TransientBytes32MapReader();
        delegateReader = new TransientBytes32MapDelegateReader();
        transactionSeed = new TransientBytes32MapTransactionSeed(KEY_A, VALUE_A);
    }

    //////////////////////////////////////////////////
    //                 Construction                 //
    //////////////////////////////////////////////////

    /// @notice Fresh handles are unique and isolate entries and lengths.
    function testCreateReturnsFreshIsolatedHandles() public {
        TransientBytes32Map firstMap = harness.createMap();
        TransientBytes32Map secondMap = harness.createMap();

        assertTrue(TransientBytes32Map.unwrap(firstMap) != TransientBytes32Map.unwrap(secondMap));
        assertTrue(harness.setEntry(firstMap, KEY_A, VALUE_A));
        assertFalse(harness.containsOnly(secondMap, KEY_A));
        assertEq(harness.getEntry(secondMap, KEY_A), bytes32(0));
        assertEq(harness.lengthOf(secondMap), 0);

        assertTrue(harness.setEntry(secondMap, KEY_A, VALUE_B));
        assertEq(harness.getEntry(firstMap, KEY_A), VALUE_A);
        assertEq(harness.getEntry(secondMap, KEY_A), VALUE_B);
        assertEq(harness.lengthOf(firstMap), 1);
        assertEq(harness.lengthOf(secondMap), 1);
    }

    /// @notice Transient constructor state is absent in a later transaction.
    function testTransientStateResetsBetweenTransactions() public view {
        (bool exists, bytes32 value, uint256 currentLength) = transactionSeed.seededState();

        assertFalse(exists);
        assertEq(value, bytes32(0));
        assertEq(currentLength, 0);
    }

    /// @notice Adversarial keys cannot cross map or slot-family domains.
    function testSlotDomainsRemainSeparatedForAdversarialKeys() public {
        TransientBytes32Map firstMap = harness.createMap();
        TransientBytes32Map secondMap = harness.createMap();
        bytes32[] memory keys = new bytes32[](9);
        keys[0] = bytes32(0);
        keys[1] = TRANSIENT_BYTES32_MAP_COUNTER_SLOT;
        keys[2] = TRANSIENT_BYTES32_MAP_ID_DOMAIN;
        keys[3] = TRANSIENT_BYTES32_MAP_LENGTH_DOMAIN;
        keys[4] = TRANSIENT_BYTES32_MAP_KEY_DOMAIN;
        keys[5] = TRANSIENT_BYTES32_MAP_INDEX_DOMAIN;
        keys[6] = TRANSIENT_BYTES32_MAP_VALUE_DOMAIN;
        keys[7] = bytes32(type(uint256).max);
        keys[8] = TransientBytes32Map.unwrap(secondMap);

        for (uint256 index; index < keys.length; ++index) {
            assertTrue(harness.setEntry(firstMap, keys[index], bytes32(index + 1)));
        }

        assertEq(harness.lengthOf(firstMap), keys.length);
        assertEq(harness.lengthOf(secondMap), 0);

        for (uint256 index; index < keys.length; ++index) {
            assertTrue(harness.containsOnly(firstMap, keys[index]));
            assertEq(harness.getEntry(firstMap, keys[index]), bytes32(index + 1));
            assertFalse(harness.containsOnly(secondMap, keys[index]));
        }
    }

    //////////////////////////////////////////////////
    //                  Membership                  //
    //////////////////////////////////////////////////

    /// @notice Set return values distinguish insert, overwrite, and zero removal.
    function testSetReturnValueTracksMembershipChanges() public {
        TransientBytes32Map map = harness.createMap();

        assertFalse(harness.setEntry(map, KEY_A, bytes32(0)));
        assertTrue(harness.setEntry(map, KEY_A, VALUE_A));
        assertFalse(harness.setEntry(map, KEY_A, VALUE_B));
        assertTrue(harness.setEntry(map, KEY_A, bytes32(0)));
        assertFalse(harness.setEntry(map, KEY_A, bytes32(0)));
        assertEq(harness.lengthOf(map), 0);
    }

    /// @notice Zero is a valid key while zero values always mean absence.
    function testZeroKeyAndZeroValueSemantics() public {
        TransientBytes32Map map = harness.createMap();

        assertTrue(harness.setEntry(map, bytes32(0), VALUE_A));
        assertTrue(harness.containsOnly(map, bytes32(0)));
        assertEq(harness.getEntry(map, bytes32(0)), VALUE_A);
        (bool exists, bytes32 value) = harness.tryGetEntry(map, bytes32(0));
        assertTrue(exists);
        assertEq(value, VALUE_A);

        assertTrue(harness.setEntry(map, bytes32(0), bytes32(0)));
        assertFalse(harness.containsOnly(map, bytes32(0)));
        assertEq(harness.getEntry(map, bytes32(0)), bytes32(0));
        (exists, value) = harness.tryGetEntry(map, bytes32(0));
        assertFalse(exists);
        assertEq(value, bytes32(0));
        assertEq(harness.lengthOf(map), 0);
    }

    /// @notice Remove is idempotent and membership, value, and length stay consistent.
    function testRemoveAndReadConsistencyAcrossUpdates() public {
        TransientBytes32Map map = harness.createMap();

        assertFalse(harness.removeEntry(map, KEY_A));
        assertTrue(harness.setEntry(map, KEY_A, VALUE_A));
        _assertEntry(harness, map, KEY_A, true, VALUE_A, 1);
        assertFalse(harness.setEntry(map, KEY_A, VALUE_C));
        _assertEntry(harness, map, KEY_A, true, VALUE_C, 1);
        assertTrue(harness.removeEntry(map, KEY_A));
        _assertEntry(harness, map, KEY_A, false, bytes32(0), 0);
        assertFalse(harness.removeEntry(map, KEY_A));
    }

    //////////////////////////////////////////////////
    //                 Enumeration                 //
    //////////////////////////////////////////////////

    /// @notice at and tryAt return valid entries and handle an empty boundary.
    function testAtAndTryAtForValidAndOutOfBoundsIndices() public {
        TransientBytes32Map map = harness.createMap();
        harness.setEntry(map, KEY_A, VALUE_A);
        harness.setEntry(map, KEY_B, VALUE_B);

        _assertAt(harness, map, 0, KEY_A, VALUE_A);
        _assertAt(harness, map, 1, KEY_B, VALUE_B);
        _assertTryAt(harness, map, 0, true, KEY_A, VALUE_A);
        _assertTryAt(harness, map, 1, true, KEY_B, VALUE_B);
        _assertTryAt(harness, map, 2, false, bytes32(0), bytes32(0));

        vm.expectRevert(
            abi.encodeWithSelector(TransientBytes32MapLib.TransientBytes32MapLib__IndexOutOfBounds.selector, 2, 2)
        );
        harness.atEntry(map, 2);
    }

    /// @notice Out-of-bounds errors include both the requested index and length.
    function testAtErrorReportsIndexAndLength() public {
        TransientBytes32Map map = harness.createMap();

        vm.expectRevert(
            abi.encodeWithSelector(TransientBytes32MapLib.TransientBytes32MapLib__IndexOutOfBounds.selector, 7, 0)
        );
        harness.atEntry(map, 7);
    }

    /// @notice entries returns dense current key-value pairs after updates and removals.
    function testEntriesReturnsDenseCurrentPairs() public {
        TransientBytes32Map map = harness.createMap();
        harness.setEntry(map, KEY_A, VALUE_A);
        harness.setEntry(map, KEY_B, VALUE_B);
        harness.setEntry(map, KEY_C, VALUE_C);
        harness.setEntry(map, KEY_B, VALUE_D);
        harness.removeEntry(map, KEY_A);

        TransientBytes32MapEntry[] memory mapEntries = harness.entriesOf(map);

        assertEq(mapEntries.length, 2);
        assertEq(mapEntries[0].key, KEY_C);
        assertEq(mapEntries[0].value, VALUE_C);
        assertEq(mapEntries[1].key, KEY_B);
        assertEq(mapEntries[1].value, VALUE_D);
    }

    /// @notice Removing first, middle, and last entries uses swap-and-pop density.
    function testRemovalUsesSwapAndPopForFirstMiddleAndLast() public {
        TransientBytes32Map firstRemoved = _createFourEntryMap();
        TransientBytes32Map middleRemoved = _createFourEntryMap();
        TransientBytes32Map lastRemoved = _createFourEntryMap();

        assertTrue(harness.removeEntry(firstRemoved, KEY_A));
        _assertAt(harness, firstRemoved, 0, KEY_D, VALUE_D);
        _assertAt(harness, firstRemoved, 1, KEY_B, VALUE_B);
        _assertAt(harness, firstRemoved, 2, KEY_C, VALUE_C);

        assertTrue(harness.removeEntry(middleRemoved, KEY_B));
        _assertAt(harness, middleRemoved, 0, KEY_A, VALUE_A);
        _assertAt(harness, middleRemoved, 1, KEY_D, VALUE_D);
        _assertAt(harness, middleRemoved, 2, KEY_C, VALUE_C);

        assertTrue(harness.removeEntry(lastRemoved, KEY_D));
        _assertAt(harness, lastRemoved, 0, KEY_A, VALUE_A);
        _assertAt(harness, lastRemoved, 1, KEY_B, VALUE_B);
        _assertAt(harness, lastRemoved, 2, KEY_C, VALUE_C);
    }

    /// @notice Reinserting a removed key appends it after the dense entries.
    function testReinsertionAppendsAfterSwapAndPop() public {
        TransientBytes32Map map = _createFourEntryMap();

        harness.removeEntry(map, KEY_B);
        assertTrue(harness.setEntry(map, KEY_B, VALUE_D));

        _assertAt(harness, map, 0, KEY_A, VALUE_A);
        _assertAt(harness, map, 1, KEY_D, VALUE_D);
        _assertAt(harness, map, 2, KEY_C, VALUE_C);
        _assertAt(harness, map, 3, KEY_B, VALUE_D);
    }

    //////////////////////////////////////////////////
    //              Call Context Semantics           //
    //////////////////////////////////////////////////

    /// @notice Transient state survives an external self-call in the same context.
    function testStateSurvivesExternalSelfCall() public {
        (bool exists, bytes32 value, uint256 currentLength) = harness.createSetAndReadThroughSelf(KEY_A, VALUE_A);

        assertTrue(exists);
        assertEq(value, VALUE_A);
        assertEq(currentLength, 1);
    }

    /// @notice Ordinary calls use the callee's isolated transient context.
    function testStateIsolatedAcrossOrdinaryCalls() public {
        (bool remoteExists, bytes32 remoteValue, bool localExists) = harness.createSetAndReadThroughOrdinaryCall(
            ordinaryReader,
            KEY_A,
            VALUE_A
        );

        assertFalse(remoteExists);
        assertEq(remoteValue, bytes32(0));
        assertTrue(localExists);
    }

    /// @notice Delegatecall shares transient state with the calling contract.
    function testStateSharedThroughDelegateCall() public {
        (bool exists, bytes32 value, uint256 currentLength) = harness.createSetAndReadThroughDelegateCall(
            delegateReader,
            KEY_A,
            VALUE_A
        );

        assertTrue(exists);
        assertEq(value, VALUE_A);
        assertEq(currentLength, 1);
    }

    //////////////////////////////////////////////////
    //                    Fuzzing                   //
    //////////////////////////////////////////////////

    /// @notice Runs one bounded operation sequence against a simple in-memory model.
    /// @dev All library calls and all assertions happen inside this one test transaction.
    /// @param seeds Fuzz seeds used to derive keys, values, and operations.
    function testFuzz_SequenceMatchesReferenceModel(bytes32[] memory seeds) public {
        uint256 operationCount = bound(seeds.length, 0, 40);
        TransientBytes32Map map = harness.createMap();
        bytes32[] memory modelKeys = new bytes32[](operationCount);
        bytes32[] memory modelValues = new bytes32[](operationCount);
        uint256 modelLength;

        for (uint256 index; index < operationCount; ++index) {
            bytes32 key = seeds[index];
            bytes32 value = uint256(seeds[index]) % 5 == 0
                ? bytes32(0)
                : keccak256(abi.encode(seeds[index], index));
            uint256 operation = uint256(seeds[index]) % 3;

            if (operation == 0) {
                bool expectedChanged;
                (modelLength, expectedChanged) = _modelSet(modelKeys, modelValues, modelLength, key, value);
                assertEq(harness.setEntry(map, key, value), expectedChanged);
            } else if (operation == 1) {
                bool expectedChanged;
                (modelLength, expectedChanged) = _modelSet(
                    modelKeys,
                    modelValues,
                    modelLength,
                    key,
                    bytes32(0)
                );
                assertEq(harness.setEntry(map, key, bytes32(0)), expectedChanged);
            } else {
                bool expectedChanged;
                (modelLength, expectedChanged) = _modelRemove(modelKeys, modelValues, modelLength, key);
                assertEq(harness.removeEntry(map, key), expectedChanged);
            }

            (bool expectedExists, bytes32 expectedValue) = _modelGet(modelKeys, modelValues, modelLength, key);
            _assertEntry(harness, map, key, expectedExists, expectedValue, modelLength);
            _assertModelMatches(harness, map, modelKeys, modelValues, modelLength);
        }
    }

    /// @notice Repeated updates preserve membership, values, and map length.
    function testFuzz_RepeatedUpdates(bytes32 key, bytes32 firstValue, bytes32 secondValue) public {
        vm.assume(firstValue != bytes32(0));
        vm.assume(secondValue != bytes32(0));

        TransientBytes32Map map = harness.createMap();

        assertTrue(harness.setEntry(map, key, firstValue));
        assertFalse(harness.setEntry(map, key, secondValue));
        _assertEntry(harness, map, key, true, secondValue, 1);
    }

    //////////////////////////////////////////////////
    //                    Helpers                   //
    //////////////////////////////////////////////////

    /// @dev Asserts an indexed entry returned by at.
    function _assertAt(
        TransientBytes32MapHarness target,
        TransientBytes32Map map,
        uint256 index,
        bytes32 expectedKey,
        bytes32 expectedValue
    ) internal view {
        (bytes32 key, bytes32 value) = target.atEntry(map, index);

        assertEq(key, expectedKey);
        assertEq(value, expectedValue);
    }

    /// @dev Asserts an indexed entry returned by tryAt.
    function _assertTryAt(
        TransientBytes32MapHarness target,
        TransientBytes32Map map,
        uint256 index,
        bool expectedExists,
        bytes32 expectedKey,
        bytes32 expectedValue
    ) internal view {
        (bool exists, bytes32 key, bytes32 value) = target.tryAtEntry(map, index);

        assertEq(exists, expectedExists);
        assertEq(key, expectedKey);
        assertEq(value, expectedValue);
    }

    /// @dev Returns a map populated in insertion order with four entries.
    function _createFourEntryMap() internal returns (TransientBytes32Map map) {
        map = harness.createMap();
        harness.setEntry(map, KEY_A, VALUE_A);
        harness.setEntry(map, KEY_B, VALUE_B);
        harness.setEntry(map, KEY_C, VALUE_C);
        harness.setEntry(map, KEY_D, VALUE_D);
    }

    /// @dev Asserts that all read APIs agree for one key and length.
    function _assertEntry(
        TransientBytes32MapHarness target,
        TransientBytes32Map map,
        bytes32 key,
        bool expectedExists,
        bytes32 expectedValue,
        uint256 expectedLength
    ) internal view {
        (bool exists, bytes32 value) = target.tryGetEntry(map, key);
        (bool contained, uint256 currentLength) = target.containsEntry(map, key);

        assertEq(exists, expectedExists);
        assertEq(contained, expectedExists);
        assertEq(value, expectedValue);
        assertEq(target.getEntry(map, key), expectedValue);
        assertEq(currentLength, expectedLength);
    }

    /// @dev Asserts exact dense state and bulk entries against the reference model.
    function _assertModelMatches(
        TransientBytes32MapHarness target,
        TransientBytes32Map map,
        bytes32[] memory modelKeys,
        bytes32[] memory modelValues,
        uint256 modelLength
    ) internal view {
        assertEq(target.lengthOf(map), modelLength);

        TransientBytes32MapEntry[] memory actualEntries = target.entriesOf(map);
        assertEq(actualEntries.length, modelLength);

        for (uint256 index; index < modelLength; ++index) {
            _assertAt(target, map, index, modelKeys[index], modelValues[index]);
            assertEq(actualEntries[index].key, modelKeys[index]);
            assertEq(actualEntries[index].value, modelValues[index]);
        }

        for (uint256 index; index < modelLength; ++index) {
            _assertEntry(target, map, modelKeys[index], true, modelValues[index], modelLength);
        }
    }

    /// @dev Applies a reference set operation with zero-value removal semantics.
    function _modelSet(
        bytes32[] memory modelKeys,
        bytes32[] memory modelValues,
        uint256 modelLength,
        bytes32 key,
        bytes32 value
    ) internal pure returns (uint256 newLength, bool membershipChanged) {
        if (value == bytes32(0)) {
            return _modelRemove(modelKeys, modelValues, modelLength, key);
        }

        for (uint256 index; index < modelLength; ++index) {
            if (modelKeys[index] == key) {
                modelValues[index] = value;
                return (modelLength, false);
            }
        }

        modelKeys[modelLength] = key;
        modelValues[modelLength] = value;
        return (modelLength + 1, true);
    }

    /// @dev Applies a reference swap-and-pop removal operation.
    function _modelRemove(
        bytes32[] memory modelKeys,
        bytes32[] memory modelValues,
        uint256 modelLength,
        bytes32 key
    ) internal pure returns (uint256 newLength, bool membershipChanged) {
        for (uint256 index; index < modelLength; ++index) {
            if (modelKeys[index] == key) {
                uint256 lastIndex = modelLength - 1;
                modelKeys[index] = modelKeys[lastIndex];
                modelValues[index] = modelValues[lastIndex];
                return (lastIndex, true);
            }
        }

        return (modelLength, false);
    }

    /// @dev Looks up one key in the reference model.
    function _modelGet(
        bytes32[] memory modelKeys,
        bytes32[] memory modelValues,
        uint256 modelLength,
        bytes32 key
    ) internal pure returns (bool exists, bytes32 value) {
        for (uint256 index; index < modelLength; ++index) {
            if (modelKeys[index] == key) {
                return (true, modelValues[index]);
            }
        }
    }
}
