// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice A receiver contract used to demonstrate low-level calls.
// forge-lint: disable-next-item(locked-ether)
contract CallTarget {
    uint256 public storedValue;

    event ValueUpdated(uint256 previousValue, uint256 newValue);
    event EtherReceived(address indexed sender, uint256 amount);

    /// @notice Updates the stored value and returns the value that was stored.
    function setValue(uint256 newValue) external returns (uint256) {
        uint256 previousValue = storedValue;
        storedValue = newValue;
        emit ValueUpdated(previousValue, newValue);
        return storedValue;
    }

    /// @notice Accepts ETH sent with empty calldata.
    receive() external payable {
        emit EtherReceived(msg.sender, msg.value);
    }

    /// @notice Always reverts so callers can exercise their failure handling.
    function deliberatelyRevert() external pure {
        revert("CallTarget: deliberate revert");
    }
}
