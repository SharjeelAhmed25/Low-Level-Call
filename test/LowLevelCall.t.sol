// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CallTarget} from "../src/CallTarget.sol";
import {LowLevelCall} from "../src/LowLevelCall.sol";

contract RevertingFallback {
    fallback() external payable {
        revert("fallback rejected call");
    }

    receive() external payable {
        revert("receiver rejected ETH");
    }
}

contract ReentrantReceiver {
    LowLevelCall private immutable caller;
    bool public reentryBlocked;

    constructor(LowLevelCall _caller) {
        caller = _caller;
    }

    receive() external payable {
        (bool success,) =
            address(caller).call(abi.encodeWithSelector(LowLevelCall.sendEther.selector, payable(address(this)), 0));
        reentryBlocked = !success;
    }
}

contract LowLevelCallTest is Test {
    CallTarget private target;
    LowLevelCall private caller;

    event ValueUpdated(uint256 previousValue, uint256 newValue);
    event TargetValueSet(address indexed target, uint256 value);
    event EtherSent(address indexed recipient, uint256 amount);
    event EtherReceived(address indexed sender, uint256 amount);

    function setUp() public {
        target = new CallTarget();
        caller = new LowLevelCall();
    }

    function test_setValueWithEncodedCallEmitsEventsAndReturnsValue() public {
        uint256 newValue = 42;

        vm.expectEmit(false, false, false, true, address(target));
        emit ValueUpdated(0, newValue);
        vm.expectEmit(true, false, false, true, address(caller));
        emit TargetValueSet(address(target), newValue);

        uint256 result = caller.setTargetValue(target, newValue);

        assertEq(result, newValue);
        assertEq(target.storedValue(), newValue);
    }

    function test_setValueWithSignature() public {
        uint256 result = caller.setTargetValueWithSignature(target, 55);

        assertEq(result, 55);
        assertEq(target.storedValue(), 55);
    }

    function test_setValueWithSelector() public {
        uint256 result = caller.setTargetValueWithSelector(target, 77);

        assertEq(result, 77);
        assertEq(target.storedValue(), 77);
    }

    function test_revertsWhenTargetCallFails() public {
        RevertingFallback rejectingTarget = new RevertingFallback();

        bytes memory targetError = abi.encodeWithSignature("Error(string)", "fallback rejected call");
        vm.expectRevert(abi.encodeWithSelector(LowLevelCall.CallFailed.selector, targetError));
        caller.setTargetValue(CallTarget(payable(address(rejectingTarget))), 1);
    }

    function test_revertsWhenReturnDataIsMalformed() public {
        vm.expectRevert(abi.encodeWithSelector(LowLevelCall.InvalidReturnData.selector, 0));
        caller.setTargetValue(CallTarget(payable(address(0xBEEF))), 1);
    }

    function test_sendEtherTransfersBalanceAndEmitsEvents() public {
        uint256 amount = 1 ether;
        vm.deal(address(caller), amount);

        vm.expectEmit(false, false, false, true, address(target));
        emit EtherReceived(address(caller), amount);
        vm.expectEmit(true, false, false, true, address(caller));
        emit EtherSent(address(target), amount);

        caller.sendEther(payable(address(target)), amount);

        assertEq(address(caller).balance, 0);
        assertEq(address(target).balance, amount);
    }

    function test_failedEtherTransferRevertsAndPreservesBalance() public {
        RevertingFallback rejectingRecipient = new RevertingFallback();
        uint256 amount = 1 ether;
        vm.deal(address(caller), amount);

        bytes memory recipientError = abi.encodeWithSignature("Error(string)", "receiver rejected ETH");
        vm.expectRevert(abi.encodeWithSelector(LowLevelCall.CallFailed.selector, recipientError));
        caller.sendEther(payable(address(rejectingRecipient)), amount);

        assertEq(address(caller).balance, amount);
        assertEq(address(rejectingRecipient).balance, 0);
    }

    function test_onlyOwnerCanSendEther() public {
        vm.prank(address(0xBEEF));
        vm.expectRevert(abi.encodeWithSelector(LowLevelCall.Unauthorized.selector, address(0xBEEF)));
        caller.sendEther(payable(address(target)), 1);
    }

    function test_reentrantEtherRecipientIsBlocked() public {
        ReentrantReceiver recipient = new ReentrantReceiver(caller);
        uint256 amount = 1 ether;
        vm.deal(address(caller), amount);

        caller.sendEther(payable(address(recipient)), amount);

        assertTrue(recipient.reentryBlocked());
        assertEq(address(recipient).balance, amount);
        assertEq(address(caller).balance, 0);
    }
}
