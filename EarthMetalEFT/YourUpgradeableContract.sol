// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

contract YourUpgradeableContract is
    PausableUpgradeable,
    AccessControlUpgradeable,
    UUPSUpgradeable
{
    // Define roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    /// @notice Initialize the contract, setting up roles and initial state.
    /// @dev This function replaces constructor for upgradeable contracts.
    function initialize() public initializer {
        __Pausable_init();
        __AccessControl_init();
        __UUPSUpgradeable_init();

        // Grant the deployer admin privileges
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    /// @notice Example function protected by pause state.
    /// @dev Replace with your actual logic.
    function criticalFunction() external whenNotPaused {
        // Core logic here
    }

    /// @notice Pause contract operations (only admin).
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    /// @notice Unpause contract operations (only admin).
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    /// @notice Authorization for contract upgrades (only admin).
    /// @param newImplementation The address of the new implementation.
    function _authorizeUpgrade(address newImplementation) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}

    /// @notice Optional: Function to grant a role to an account.
    /// @param role The role to grant.
    /// @param account The address to assign the role to.
    function grantRole(bytes32 role, address account) public override {
        super.grantRole(role, account);
    }

    /// @notice Optional: Function to revoke a role from an account.
    /// @param role The role to revoke.
    /// @param account The address to remove the role from.
    function revokeRole(bytes32 role, address account) public override {
        super.revokeRole(role, account);
    }
}