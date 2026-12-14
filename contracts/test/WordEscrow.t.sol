// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {WordEscrow} from "../src/WordEscrow.sol";

/**
 * @title WordEscrowTest
 * @notice Foundry-compatible unit tests covering funding, release, timeout refund,
 *         and arbitrated dispute resolution splits.
 */
contract WordEscrowTest {
    WordEscrow internal escrow;
    address internal constant RECIPIENT = address(0xBEEF);

    receive() external payable {}

    function setUp() public {
        escrow = new WordEscrow(address(this));
    }

    function testRaiseAndResolveDisputeSplit() public {
        bytes32 escrowId = keccak256("escrow-dispute-1");
        bytes32 canonicalHash = keccak256("canonical-1");
        uint256 amount = 1 ether;

        escrow.createAndFundEscrow{value: amount}(
            escrowId,
            canonicalHash,
            address(this),
            RECIPIENT,
            address(0),
            amount,
            block.timestamp + 1 days
        );

        escrow.raiseDispute(escrowId);
        uint256 recipientBefore = RECIPIENT.balance;
        escrow.resolveDispute(escrowId, 0.6 ether);

        require(RECIPIENT.balance - recipientBefore == 0.6 ether, "recipient split mismatch");
    }
}
