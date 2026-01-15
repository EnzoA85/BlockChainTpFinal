// SPDX-License-Identifier: MIT

pragma solidity 0.8.26;

import "forge-std/Script.sol";
import {SimplevotingSystem} from "../src/SimplevotingSystem.sol";

contract DeploySimpleVotingSystem is Script {

    function run() external returns (SimplevotingSystem) {

        vm.startBroadcast();
        SimplevotingSystem votingSystem = new SimplevotingSystem();
        vm.stopBroadcast();
        return votingSystem;
    }
}