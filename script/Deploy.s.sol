// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";
import {CallTarget} from "../src/CallTarget.sol";
import {LowLevelCall} from "../src/LowLevelCall.sol";

contract Deploy is Script {
    function run() external {
        vm.startBroadcast();

        CallTarget target = new CallTarget();
        LowLevelCall caller = new LowLevelCall();

        vm.stopBroadcast();

        console2.log("CallTarget deployed at:", address(target));
        console2.log("LowLevelCall deployed at:", address(caller));
    }
}
