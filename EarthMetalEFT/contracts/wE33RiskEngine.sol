// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract wE33RiskEngine is ReentrancyGuard, AccessControl {
    IERC20 public immutable collateral;

    bytes32 public constant LIQUIDATOR_ROLE = keccak256("LIQUIDATOR_ROLE");

    struct Account {
        uint256 collateralAmt; // Collateral deposited
        uint256 debtAmt;       // Debt owed
        bool active;           // Is account active
    }

    mapping(address => Account) public accounts;

    // Thresholds and bonuses (basis points)
    uint256 public constant LIQ_THRESHOLD = 7500; // 75%
    uint256 public constant LIQ_BONUS = 10500;    // 105%

    // Events
    event Liquidation(address indexed user, address indexed liquidator, uint256 repayAmt, uint256 seizedAmt);
    event CollateralDeposited(address indexed user, uint256 amount);
    event DebtIncurred(address indexed user, uint256 amount);
    event AccountClosed(address indexed user);

    constructor(address _collateral) {
        require(_collateral != address(0), "Invalid collateral");
        collateral = IERC20(_collateral);
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(LIQUIDATOR_ROLE, msg.sender); // Admin can assign to other addresses
    }

    // Users deposit collateral
    function depositCollateral(uint256 amount) external nonReentrant {
        require(amount > 0, "Zero deposit");
        require(collateral.transferFrom(msg.sender, address(this), amount), "Transfer failed");
        accounts[msg.sender].collateralAmt += amount;
        accounts[msg.sender].active = true;
        emit CollateralDeposited(msg.sender, amount);
    }

    // Users incur debt (e.g., borrow)
    function incurDebt(address user, uint256 amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(user != address(0), "Invalid user");
        require(amount > 0, "Zero amount");
        accounts[user].debtAmt += amount;
        accounts[user].active = true;
        emit DebtIncurred(user, amount);
    }

    // Calculate health factor scaled by 10,000
    function healthFactor(address user) public view returns (uint256) {
        Account memory a = accounts[user];
        if (a.debtAmt == 0) return type(uint256).max; // No debt, safe
        if (a.collateralAmt == 0) return 0; // No collateral, unsafe
        return (a.collateralAmt * 10000) / a.debtAmt;
    }

    // Liquidate under-collateralized accounts
    function liquidate(address user) external onlyRole(LIQUIDATOR_ROLE) nonReentrant {
        uint256 hf = healthFactor(user);
        require(hf < LIQ_THRESHOLD, "HF above threshold");
        Account storage a = accounts[user];
        require(a.active, "Inactive account");
        uint256 repayAmt = a.debtAmt;
        uint256 seizeAmt = (repayAmt * LIQ_BONUS) / 10000;

        require(collateral.transferFrom(msg.sender, address(this), repayAmt), "Collateral transfer failed");
        require(collateral.transfer(msg.sender, seizeAmt), "Seize transfer failed");

        // Reset debt and reduce collateral
        a.debtAmt = 0;
        require(a.collateralAmt >= seizeAmt, "Seized exceeds collateral");
        a.collateralAmt -= seizeAmt;

        // Optional: deactivate account if collateral and debt are cleared
        if (a.collateralAmt == 0 && a.debtAmt == 0) {
            a.active = false;
            emit AccountClosed(user);
        }

        emit Liquidation(user, msg.sender, repayAmt, seizeAmt);
    }

    // Users withdraw collateral if not under liquidation
    function withdrawCollateral(uint256 amount) external nonReentrant {
        require(amount > 0, "Zero withdraw");
        Account storage a = accounts[msg.sender];
        require(a.collateralAmt >= amount, "Insufficient collateral");
        require(a.debtAmt == 0, "Active debt");
        a.collateralAmt -= amount;
        if (a.collateralAmt == 0 && a.debtAmt == 0) {
            a.active = false;
            emit AccountClosed(msg.sender);
        }
        require(collateral.transfer(msg.sender, amount), "Transfer failed");
    }

    // Admin functions to manage roles
    function grantLiquidatorRole(address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        grantRole(LIQUIDATOR_ROLE, account);
    }

    function revokeLiquidatorRole(address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        revokeRole(LIQUIDATOR_ROLE, account);
    }
}