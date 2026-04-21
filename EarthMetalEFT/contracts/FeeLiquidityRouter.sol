// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

contract FeeLiquidityRouter is Initializable, UUPSUpgradeable, AccessControlUpgradeable, ReentrancyGuardUpgradeable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    // Wallets
    address public liquidityWallet;  // e.g., your liquidity pool address
    address public treasuryWallet;   // e.g., your treasury or fee collection address

    // Fee parameters
    uint256 public maxFeeBps;  // e.g., 500 for 5%
    uint256 public feeBps;     // current fee (<= maxFeeBps)

    // Events
    event FeesUpdated(uint256 newFeeBps);
    event MaxFeeUpdated(uint256 newMaxBps);
    event WalletsUpdated(address liquidityWallet, address treasuryWallet);
    event FeeRouterSet(address feeRouter);
    event FeeSplit(address sender, uint256 amount, uint256 feeAmount, uint256 toLiquidity, uint256 toTreasury);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() initializer {}

    function initialize() public initializer {
        __Ownable_init();
        __UUPSUpgradeable_init();
        __AccessControl_init();
        __ReentrancyGuard_init();

        // Set default wallets (replace with your actual addresses)
        liquidityWallet = 0xb71CAb9c1C2fEC09Ed84269dA6353Fb0a19CFf8d; // your liquidity wallet
        treasuryWallet = 0x8B8143864297858b81d02b76dF2a5C1824eA01E8;  // your treasury/wallet

        // Set initial max fee and fee
        maxFeeBps = 500; // 5%
        feeBps = 200;    // 2%

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Authorization for upgrade
    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}

    // Admin: update current fee (must be <= maxFeeBps)
    function setFeeBps(uint256 newFeeBps) external onlyRole(ADMIN_ROLE) {
        require(newFeeBps <= maxFeeBps, "Fee exceeds max");
        feeBps = newFeeBps;
        emit FeesUpdated(newFeeBps);
    }

    // Admin: update maximum fee
    function setMaxFeeBps(uint256 newMaxBps) external onlyRole(ADMIN_ROLE) {
        require(newMaxBps >= feeBps, "Less than current fee");
        maxFeeBps = newMaxBps;
        emit MaxFeeUpdated(newMaxBps);
    }

    // Admin: update liquidity and treasury wallets
    function setWallets(address _liquidityWallet, address _treasuryWallet) external onlyRole(ADMIN_ROLE) {
        require(_liquidityWallet != address(0), "Invalid liquidity wallet");
        require(_treasuryWallet != address(0), "Invalid treasury wallet");
        liquidityWallet = _liquidityWallet;
        treasuryWallet = _treasuryWallet;
        emit WalletsUpdated(_liquidityWallet, _treasuryWallet);
    }

    // Route ETH fee: split between liquidity and treasury
    function routeFee() external payable nonReentrant {
        require(treasuryWallet != address(0), "Fee router not set");
        uint256 amount = msg.value;
        uint256 feeAmount = (amount * feeBps) / 10000;
        uint256 toLiquidity = feeAmount / 2;
        uint256 toTreasury = feeAmount - toLiquidity; // handle odd values

        // Send ETH split
        (bool successLiq, ) = liquidityWallet.call{value: toLiquidity}("");
        require(successLiq, "Liquidity transfer failed");
        (bool successTres, ) = treasuryWallet.call{value: toTreasury}("");
        require(successTres, "Treasury transfer failed");

        emit FeeSplit(msg.sender, amount, feeAmount, toLiquidity, toTreasury);
    }

    // Fallback to accept ETH
    receive() external payable {}
}
