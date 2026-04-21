// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract wE33Options is ReentrancyGuard {
    IERC20 public immutable wE33;

    struct Option {
        address seller;        // Seller address
        uint256 strike;        // Strike price in wei
        uint256 expiry;        // Expiry timestamp
        uint256 amount;        // Amount of underlying tokens
        uint256 premium;       // Premium paid by buyer (if any)
        bool isCall;           // True for call, false for put
        bool exercised;        // Has the option been exercised?
        bool canceled;         // Has the option been canceled?
        address buyer;         // Buyer address (set on purchase)
    }

    uint256 public nextId;

    // Mapping from option ID to Option
    mapping(uint256 => Option) public options;

    // Events
    event OptionWritten(uint256 indexed id, address indexed seller);
    event OptionPurchased(uint256 indexed id, address indexed buyer, uint256 premium);
    event OptionExercised(uint256 indexed id, address indexed buyer);
    event OptionCanceled(uint256 indexed id, address indexed seller);
    event CollateralWithdrawn(address indexed seller, uint256 amount);
    event CollateralDeposited(address indexed seller, uint256 amount);
    event PremiumPaid(uint256 indexed id, address indexed buyer, uint256 amount);

    constructor(address _wE33) {
        require(_wE33 != address(0), "Invalid token");
        wE33 = IERC20(_wE33);
    }

    // Seller writes an option, depositing collateral
    function writeOption(
        uint256 strike,
        uint256 expiry,
        uint256 amount,
        bool isCall
    ) external nonReentrant returns (uint256 id) {
        require(expiry > block.timestamp, "Expiry must be in future");
        require(amount > 0, "Amount > 0");
        uint256 collateral = isCall ? amount : strike * amount;
        require(wE33.transferFrom(msg.sender, address(this), collateral), "Collateral transfer failed");

        id = nextId++;
        options[id] = Option({
            seller: msg.sender,
            strike: strike,
            expiry: expiry,
            amount: amount,
            premium: 0,
            isCall: isCall,
            exercised: false,
            canceled: false,
            buyer: address(0)
        });

        emit OptionWritten(id, msg.sender);
    }

    // Buyer purchases option, pays premium
    function buyOption(uint256 id, uint256 premium) external payable nonReentrant {
        Option storage opt = options[id];
        require(!opt.exercised, "Already exercised");
        require(!opt.canceled, "Option canceled");
        require(block.timestamp < opt.expiry, "Option expired");
        require(opt.buyer == address(0), "Already purchased");
        require(premium > 0, "Premium > 0");
        require(msg.value >= premium, "Insufficient premium");
        opt.buyer = msg.sender;
        opt.premium = premium;
        // Premium is sent to seller immediately
        payable(opt.seller).transfer(premium);
        emit OptionPurchased(id, msg.sender, premium);
    }

    // Exercise the option before expiry
    function exercise(uint256 id) external nonReentrant {
        Option storage opt = options[id];
        require(!opt.exercised, "Already exercised");
        require(!opt.canceled, "Option canceled");
        require(block.timestamp < opt.expiry, "Expired");
        require(msg.sender == opt.buyer, "Not buyer");
        uint256 payoff = opt.amount * opt.strike;
        opt.exercised = true;

        // Transfer the payoff to the buyer
        require(wE33.transfer(msg.sender, payoff), "Payoff transfer failed");

        // Optional: handle collateral release or burn after exercise
        // For now, collateral remains in contract (can add a withdraw function)

        emit OptionExercised(id, msg.sender);
    }

    // Seller cancels the option before purchase or exercise
    function cancelOption(uint256 id) external nonReentrant {
        Option storage opt = options[id];
        require(msg.sender == opt.seller, "Not seller");
        require(!opt.exercised, "Already exercised");
        require(!opt.canceled, "Already canceled");
        require(opt.buyer == address(0), "Already purchased");
        opt.canceled = true;

        // Refund collateral to seller
        uint256 collateral = opt.isCall ? opt.amount : opt.strike * opt.amount;
        require(wE33.transfer(opt.seller, collateral), "Collateral refund failed");

        emit OptionCanceled(id, msg.sender);
    }

    // Seller withdraws collateral after cancellation
    function withdrawCollateral(uint256 id) external nonReentrant {
        Option storage opt = options[id];
        require(opt.canceled, "Option not canceled");
        require(msg.sender == opt.seller, "Not seller");
        uint256 collateral = opt.isCall ? opt.amount : opt.strike * opt.amount;
        require(wE33.transfer(msg.sender, collateral), "Collateral transfer failed");
        // Mark as withdrawn (optional)
        delete options[id];
        emit CollateralWithdrawn(msg.sender, collateral);
    }

    // Optional: add functions to view option details
    function getOption(uint256 id) external view returns (Option memory) {
        return options[id];
    }
}