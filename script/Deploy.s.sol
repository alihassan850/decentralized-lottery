// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import "../src/Assignment.sol";
contract Deploy is Script {
    function run() external {
        vm.startBroadcast();
        IERC20 token; IVRFCoordinator vrf;
        bool local=vm.envOr("LOCAL_MODE",true);
        if (local) { token=new TestUSDC(); vrf=new MockVRF(); }
        else { token=IERC20(vm.envAddress("USDC")); vrf=IVRFCoordinator(vm.envAddress("VRF_COORDINATOR")); }
        Lottery l=new Lottery(token,vrf,local ? bytes32(0) : vm.envBytes32("VRF_KEY_HASH"),local ? uint256(1) : vm.envUint("VRF_SUB_ID"),vm.envOr("ENTRY_SECONDS",uint256(60)),5e6,uint32(vm.envOr("CALLBACK_GAS",uint256(300000))),uint16(vm.envOr("CONFIRMATIONS",uint256(3))),vm.envOr("NATIVE_PAYMENT",false));
        console2.log("Lottery",address(l)); console2.log("Token",address(token)); console2.log("Coordinator",address(vrf));
        vm.stopBroadcast();
    }
}
