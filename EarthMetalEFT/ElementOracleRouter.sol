// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

contract ElementOracleRouter is
    AccessControlUpgradeable,
    UUPSUpgradeable
{
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    // Price per gram in USD, scaled by 1e8 (e.g., $123.45 = 12345000000)
    mapping(uint8 => uint256) public elementPriceUSD;
    uint8 public constant ELEMENT_COUNT = 33;

    event PriceUpdated(uint8 indexed elementId, uint256 price);

    function initialize() public initializer {
        __AccessControlUpgradeable_init();
        __UUPSUpgradeable_init();

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ORACLE_ROLE, msg.sender);
    }

    // Set price for an element (only ORACLE_ROLE)
    function setPrice(uint8 elementId, uint256 price) external onlyRole(ORACLE_ROLE) {
        require(elementId > 0 && elementId <= ELEMENT_COUNT, "Invalid elementId");
        elementPriceUSD[elementId] = price;
        emit PriceUpdated(elementId, price);
    }

    // Get price of an element
    function getPrice(uint8 elementId) external view returns (uint256) {
        require(elementId > 0 && elementId <= ELEMENT_COUNT, "Invalid elementId");
        return elementPriceUSD[elementId];
    }

    // Authorization for upgrade
    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}
}