// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

// SimpleAuction contract allows users to bid on an auction, with only the owner able to start and end it.
contract SimpleAuction {
    // Custom errors for specific failure conditions, providing clear error messages.
    error InsufficientDuration(); // Duration must be at least 1 minute.
    error AuctionNotActive();     // Auction has not started.
    error AuctionAlreadyEnded();  // Auction has already ended.
    error BidTooLow();            // Bid is not higher than the current highest bid.
    error AuctionAlreadyStarted(); // Auction is already in progress.
    error AuctionNotYetEnded();   // Auction has not yet reached its end time.

    // Events to log important state changes for front-end or off-chain monitoring.
    event AuctionStarted(uint256 endTime, bool isActive); // Emitted when the auction starts.
    event NewHighestBid(uint256 amount, address bidder);  // Emitted when a new highest bid is placed.
    event AuctionEnded(address winner, uint256 amount);   // Emitted when the auction ends.

    // State variables to track auction details.
    address public immutable owner; // Address of the contract owner, set at deployment.
    uint256 public auctionEndTime; // Timestamp when the auction will end.
    bool public isAuctionActive;   // Indicates if the auction is currently active.
    bool public hasAuctionEnded;   // Indicates if the auction has been finalized.
    uint256 public highestBid;     // Current highest bid amount in wei.
    address public highestBidder;  // Address of the current highest bidder.

    // Constructor sets the deployer as the owner.
    constructor() {
        owner = msg.sender;
    }

    // Modifier to restrict functions to the contract owner.
    modifier onlyOwner() {
        require(msg.sender == owner, "Only the owner can call this function");
        _;
    }

    // Starts the auction with a specified duration.
    // @param _duration Duration of the auction in seconds.
    function startAuction(uint256 _duration) external onlyOwner {
        // Ensure the duration is at least 1 minute to prevent unreasonably short auctions.
        if (_duration < 1 minutes) {
            revert InsufficientDuration();
        }

        // Prevent starting a new auction if one is already active and not ended.
        if (isAuctionActive && !hasAuctionEnded) {
            revert AuctionAlreadyStarted();
        }

        // Reset auction state for a new auction.
        auctionEndTime = block.timestamp + _duration;
        isAuctionActive = true;
        hasAuctionEnded = false;
        highestBid = 0;
        highestBidder = address(0);

        // Emit event to notify that the auction has started.
        emit AuctionStarted(auctionEndTime, isAuctionActive);
    }

    // Allows users to place a bid by sending Ether.
    function bid() external payable {
        // Check if the auction is active.
        if (!isAuctionActive) {
            revert AuctionNotActive();
        }

        // Check if the auction has ended based on the end time.
        if (block.timestamp > auctionEndTime) {
            revert AuctionAlreadyEnded();
        }

        // Ensure the bid is higher than the current highest bid.
        if (msg.value <= highestBid) {
            revert BidTooLow();
        }

        // Refund the previous highest bidder, if any.
        if (highestBidder != address(0)) {
            (bool success, ) = highestBidder.call{value: highestBid}("");
            require(success, "Refund to previous bidder failed");
        }

        // Update the highest bid and bidder.
        highestBid = msg.value;
        highestBidder = msg.sender;

        // Emit event to notify of the new highest bid.
        emit NewHighestBid(highestBid, highestBidder);
    }

    // Ends the auction and transfers the highest bid to the owner.
    function endAuction() external onlyOwner {
        // Ensure the auction duration has passed.
        if (block.timestamp < auctionEndTime) {
            revert AuctionNotYetEnded();
        }

        // Prevent re-ending an already ended auction.
        if (hasAuctionEnded) {
            revert AuctionAlreadyEnded();
        }

        // Mark the auction as ended and inactive.
        isAuctionActive = false;
        hasAuctionEnded = true;

        // Transfer the highest bid to the owner, if there was a bid.
        if (highestBidder != address(0)) {
            (bool success, ) = owner.call{value: highestBid}("");
            require(success, "Transfer to owner failed");
        }

        // Emit event to notify that the auction has ended.
        emit AuctionEnded(highestBidder, highestBid);
    }
}