// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {CallTarget} from "./CallTarget.sol";

/// @notice Demonstrates contract interaction and ETH transfers with low-level call.
contract LowLevelCall {
    error CallFailed(bytes returnData);
    error InvalidReturnData(uint256 length);
    error Unauthorized(address caller);
    error ReentrantCall();
    error InvalidRecipient();

    address public immutable owner;
    bool private entered;

    event TargetValueSet(address indexed target, uint256 value);
    event EtherSent(address indexed recipient, uint256 amount);
    event EtherReceived(address indexed sender, uint256 amount);

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized(msg.sender);
        _;
    }

    modifier nonReentrant() {
        if (entered) revert ReentrantCall();
        entered = true;
        _;
        entered = false;
    }

    /// @notice Funds this contract so it can send ETH with `sendEther`.
    receive() external payable {
        emit EtherReceived(msg.sender, msg.value);
    }

    /// @notice Calls CallTarget.setValue using ABI-encoded calldata.
    function setTargetValue(CallTarget target, uint256 newValue) external nonReentrant returns (uint256 result) {
        bytes memory callData = abi.encodeCall(CallTarget.setValue, (newValue));
        // nonReentrant sets entered before this external interaction.
        // forge-lint: disable-next-line(reentrancy-no-eth)
        (bool success, bytes memory returnData) = address(target).call(callData);

        if (!success) revert CallFailed(returnData);
        if (returnData.length != 32) revert InvalidReturnData(returnData.length);

        result = abi.decode(returnData, (uint256));
        // The guard prevents callbacks from reordering this caller event.
        // forge-lint: disable-next-line(reentrancy-events)
        emit TargetValueSet(address(target), result);
    }

    /// @notice Calls CallTarget.setValue using a function signature string.
    function setTargetValueWithSignature(CallTarget target, uint256 newValue)
        external
        nonReentrant
        returns (uint256 result)
    {
        bytes memory callData = abi.encodeWithSignature("setValue(uint256)", newValue);
        // nonReentrant sets entered before this external interaction.
        // forge-lint: disable-next-line(reentrancy-no-eth)
        (bool success, bytes memory returnData) = address(target).call(callData);

        if (!success) revert CallFailed(returnData);
        if (returnData.length != 32) revert InvalidReturnData(returnData.length);

        result = abi.decode(returnData, (uint256));
        // The guard prevents callbacks from reordering this caller event.
        // forge-lint: disable-next-line(reentrancy-events)
        emit TargetValueSet(address(target), result);
    }

    /// @notice Calls CallTarget.setValue using its function selector.
    function setTargetValueWithSelector(CallTarget target, uint256 newValue)
        external
        nonReentrant
        returns (uint256 result)
    {
        bytes memory callData = abi.encodeWithSelector(CallTarget.setValue.selector, newValue);
        // nonReentrant sets entered before this external interaction.
        // forge-lint: disable-next-line(reentrancy-no-eth)
        (bool success, bytes memory returnData) = address(target).call(callData);

        if (!success) revert CallFailed(returnData);
        if (returnData.length != 32) revert InvalidReturnData(returnData.length);

        result = abi.decode(returnData, (uint256));
        // The guard prevents callbacks from reordering this caller event.
        // forge-lint: disable-next-line(reentrancy-events)
        emit TargetValueSet(address(target), result);
    }

    /// @notice Sends ETH using a low-level call with empty calldata.
    function sendEther(address payable recipient, uint256 amount) external nonReentrant onlyOwner {
        if (recipient == address(0)) revert InvalidRecipient();

        // The explicit guard is set before this interaction and reset on return.
        // forge-lint: disable-next-line(reentrancy-eth)
        (bool success, bytes memory returnData) = recipient.call{value: amount}("");

        if (!success) revert CallFailed(returnData);

        // Reentrancy is blocked for every value-moving entry point.
        // forge-lint: disable-next-line(reentrancy-events)
        emit EtherSent(recipient, amount);
    }
}
