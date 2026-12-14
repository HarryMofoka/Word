// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {WordEscrow} from "../src/WordEscrow.sol";

/**
 * @title DeployWord
 * @notice Reference deployment script for WordEscrow.
 */
contract DeployWord {
    function run(address arbiter) external returns (WordEscrow deployed) {
        deployed = new WordEscrow(arbiter);
    }
}
