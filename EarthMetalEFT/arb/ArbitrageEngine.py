// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

contract MaxFeeLiquidityRouter is Initializable, UUPSUpgradeable, AccessControlUpgradeable, ReentrancyGuardUpgradeable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    // Wallet addresses
    address public liquidityWallet;
    address public treasuryWallet;

    // Fee parameters (basis points)
    uint256 public maxFeeBps;        // Max allowed fee (e.g., 100 = 1%)
    uint256 public currentFeeBps;    // Current fee (<= maxFeeBps)

    // Events
    event FeesUpdated(uint256 newFeeBps);
    event MaxFeeUpdated(uint256 newMaxBps);
    event WalletsUpdated(address liquidityWallet, address treasuryWallet);
    event FeesDistributed(address sender, uint256 amount, uint256 feeAmount);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() initializer {}

    function initialize(
        address _liquidityWallet,
        address _treasuryWallet,
        uint256 _initialFeeBps,
        uint256 _maxFeeBps
    ) public initializer {
        require(_liquidityWallet != address(0), "Invalid liquidity wallet");
        require(_treasuryWallet != address(0), "Invalid treasury wallet");
        require(_initialFeeBps <= _maxFeeBps, "Initial fee exceeds max");

        liquidityWallet = _liquidityWallet;
        treasuryWallet = _treasuryWallet;
        maxFeeBps = _maxFeeBps;
        currentFeeBps = _initialFeeBps;

        __AccessControl_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Authorize upgrade
    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}

    // Admin: set current fee within max limit
    function setFee(uint256 _feeBps) external onlyRole(ADMIN_ROLE) {
        require(_feeBps <= maxFeeBps, "Fee exceeds max");
        currentFeeBps = _feeBps;
        emit FeesUpdated(_feeBps);
    }

    // Admin: set max fee limit
    function setMaxFee(uint256 _maxFeeBps) external onlyRole(ADMIN_ROLE) {
        require(_maxFeeBps >= currentFeeBps, "New max lower than current fee");
        maxFeeBps = _maxFeeBps;
        emit MaxFeeUpdated(_maxFeeBps);
    }

    // Admin: update liquidity and treasury wallets
    function setWallets(address _liquidityWallet, address _treasuryWallet) external onlyRole(ADMIN_ROLE) {
        require(_liquidityWallet != address(0), "Invalid liquidity wallet");
        require(_treasuryWallet != address(0), "Invalid treasury wallet");
        liquidityWallet = _liquidityWallet;
        treasuryWallet = _treasuryWallet;
        emit WalletsUpdated(_liquidityWallet, _treasuryWallet);
    }

    // Route ETH fees, split equally
    function routeFees() external payable nonReentrant {
        uint256 amount = msg.value;
        require(amount > 0, "No ETH sent");
        uint256 feeAmount = (amount * currentFeeBps) / 10000;

        uint256 liquidityShare = feeAmount / 2;
        uint256 treasuryShare = feeAmount - liquidityShare; // handles odd numbers

        (bool successLiq, ) = liquidityWallet.call{value: liquidityShare}("");
        require(successLiq, "Liquidity transfer failed");

        (bool successTreasury, ) = treasuryWallet.call{value: treasuryShare}("");
        require(successTreasury, "Treasury transfer failed");

        emit FeesDistributed(msg.sender, amount, feeAmount);
    }

    // Fallback to receive ETH
    receive() external payable {}
}