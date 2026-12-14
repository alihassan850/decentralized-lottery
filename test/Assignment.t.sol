// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import "../src/Assignment.sol";

contract AssignmentTest is Test {
    function testDrawAndClaim() public {
        TestUSDC t=new TestUSDC(); MockVRF v=new MockVRF(); Lottery l=new Lottery(t,v,bytes32(0),1,60,5e6,200000,3,false);
        address alice=makeAddr("alice"); address bob=makeAddr("bob"); t.transfer(alice,5e6); t.transfer(bob,5e6);
        vm.startPrank(alice); t.approve(address(l),5e6); l.enter(); vm.stopPrank();
        vm.startPrank(bob); t.approve(address(l),5e6); l.enter(); vm.stopPrank();
        vm.expectRevert(); l.performUpkeep(""); vm.warp(l.deadline()); (bool ready,)=l.checkUpkeep(""); assertTrue(ready);
        l.performUpkeep(""); assertTrue(l.drawing()); vm.expectRevert(); l.performUpkeep("");
        uint256[] memory words=new uint256[](1); vm.expectRevert(); l.rawFulfillRandomWords(l.requestId(),words);
        v.fulfill(l.requestId(),1); assertEq(l.round(),2); assertEq(l.winnings(bob),10e6); assertFalse(l.drawing());
        vm.prank(bob); l.claim(); assertEq(t.balanceOf(bob),10e6); assertEq(l.winnings(bob),0);
    }
}
