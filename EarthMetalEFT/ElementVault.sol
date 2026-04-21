// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

contract ElementVault is
    AccessControlUpgradeable,
    UUPSUpgradeable
{
    bytes32 public constant VAULT_MANAGER_ROLE = keccak256("VAULT_MANAGER_ROLE");

    struct ElementBatch {
        uint8 elementId;        // 1-33
        uint256 weightGrams;    // physical weight
        string serialNumber;    // serial number
        string vaultLocation;   // e.g., "Dubai DMCC"
        string purity;          // e.g., "99.99%"
        bool exists;
    }

    mapping(uint256 => ElementBatch) public batches;
    uint256 public nextBatchId;

    function initialize() public initializer {
        __AccessControl_init();
        __UUPSUpgradeable_init();

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(VAULT_MANAGER_ROLE, msg.sender);
    }

    function registerBatch(
        uint8 elementId,
        uint256 weightGrams,
        string memory serialNumber,
        string memory purity,
        string memory vaultLocation
    ) external onlyRole(VAULT_MANAGER_ROLE) {
        batches[nextBatchId] = ElementBatch(
            elementId,
            weightGrams,
            serialNumber,
            vaultLocation,
            purity,
            true
        );
        nextBatchId++;
    }

    function getBatch(uint256 batchId) external view returns (ElementBatch memory) {
        return batches[batchId];
    }

    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}
}