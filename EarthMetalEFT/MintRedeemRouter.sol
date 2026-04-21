// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

import "./ElementVault.sol";
import "./E33Token.sol";

contract MintRedeemRouter is
    AccessControlUpgradeable,
    UUPSUpgradeable
{
    bytes32 public constant AUTHORIZED_PARTICIPANT = keccak256("AUTHORIZED_PARTICIPANT");

    ElementVault public vault;
    E33Token public token;

    event Minted(address indexed to, uint256 amount);
    event Redeemed(address indexed from, uint256 amount);

    function initialize(address vaultAddr, address tokenAddr) public initializer {
        __AccessControlUpgradeable_init();
        __UUPSUpgradeable_init();

        vault = ElementVault(vaultAddr);
        token = E33Token(tokenAddr);

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(AUTHORIZED_PARTICIPANT, msg.sender);
    }

    // Mint tokens to represent physical deposits (only authorized)
    function mintE33(address to, uint256 tokenAmount) external onlyRole(AUTHORIZED_PARTICIPANT) {
        token.mint(to, tokenAmount);
        emit Minted(to, tokenAmount);
    }

    // Redeem tokens for physical or USD value
    function redeemE33(uint256 tokenAmount) external {
        // Optional: restrict to authorized participants
        // require(hasRole(AUTHORIZED_PARTICIPANT, msg.sender), "Not authorized");
        token.burn(msg.sender, tokenAmount);
        emit Redeemed(msg.sender, tokenAmount);
    }

    // Authorization for upgrade
    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}
}