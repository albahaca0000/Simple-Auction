// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {SimpleAuction} from "../src/SimpleAuction.sol";

contract SimpleAuctionTest is Test {
    SimpleAuction public simpleAuction;
    address owner = makeAddr("owner");
    address user = makeAddr("user");
    address user1 = makeAddr("user1");

    function setUp() public {
        vm.prank(owner);
        simpleAuction = new SimpleAuction();

        vm.deal(user, 100 ether);
        vm.deal(user1, 100 ether);
    }

    function testownerisset() view public {
        assertEq(simpleAuction.owner(), owner);
    }

    function testStartAuctionWithValidDuration() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        assertEq(simpleAuction.isAuctionActive(),true);
    }

    function testStartAuctionRevertsIfNotOwner() public {
        uint256 duration = 2 minutes;
        vm.prank(user);
        vm.expectRevert();
        simpleAuction.startAuction(duration);
    }

    function testStartAuctionRevertsIfDurationTooShort() public {
        uint256 duration = 50;
        vm.prank(owner);
        vm.expectRevert();
        simpleAuction.startAuction(duration);
    }


    function testStartAuctionRevertsIfAlreadyActive() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(owner);
        vm.expectRevert();
        simpleAuction.startAuction(duration);
    }

    function testBidRevertsIfAuctionNotActive() public {
        vm.prank(user);
        vm.expectRevert();
        simpleAuction.bid{value: 1 ether}();
    }

    function testBidRevertsIfAuctionEnded() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.warp(block.timestamp + duration + 1);

        vm.prank(user);
        vm.expectRevert();
        simpleAuction.bid{value: 1 ether}();
    }

    function testBidRevertsIfBidTooLow() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();


        vm.prank(user1);
        vm.expectRevert();
        simpleAuction.bid{value: 1 ether}();
    }


    function testBidAcceptsFirstValidBid() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();


        assertEq(simpleAuction.highestBid(), 2 ether);
    }


    function testBidAcceptsHigherBidAndRefundsPreviousBidder() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();
        

        vm.prank(user1);
        simpleAuction.bid{value: 4 ether}();


        assertEq(user.balance, 100 ether);
    }


    function testEndAuctionRevertsIfNotOwner() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();

        vm.prank(user1);
        vm.expectRevert();
        simpleAuction.endAuction();
    }

    function testEndAuctionRevertsIfNotEndedYet() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();

        vm.prank(owner);
        vm.expectRevert();
        simpleAuction.endAuction();
    }

    function testEndAuctionRevertsIfAlreadyEnded() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();

        vm.warp(block.timestamp + duration + 1);

        vm.prank(owner);
        simpleAuction.endAuction();



        vm.prank(owner);
        vm.expectRevert();
        simpleAuction.endAuction();
    }


    function testEndAuctionTransfersFundsToOwner() public {
        uint256 duration = 2 minutes;
        vm.prank(owner);
        simpleAuction.startAuction(duration);

        vm.prank(user);
        simpleAuction.bid{value: 2 ether}();

        vm.warp(block.timestamp + duration + 1);

        vm.prank(owner);
        simpleAuction.endAuction();

        assertEq(owner.balance, 2 ether);
        assertEq(simpleAuction.highestBidder(), user);
    }

}