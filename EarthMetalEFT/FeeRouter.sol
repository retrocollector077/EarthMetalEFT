// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts/access/Ownable.sol";

contract FeeRouter is Ownable {
    address public liquidityWallet = 0xb71CAb9c1C2fEC09Ed84269dA6353Fb0a19CFf8d;
    address public treasuryWallet = 0x8B8143864297858b81d02b76dF2a5C1824eA01E8;

    event FeesDistributed(uint256 totalAmount, uint256 toLiquidity, uint256 toTreasury);

    function setWallets(address _liquidityWallet, address _treasuryWallet) external onlyOwner {
        require(_liquidityWallet != address(0), "Invalid liquidity wallet");
        require(_treasuryWallet != address(0), "Invalid treasury wallet");
        liquidityWallet = _liquidityWallet;
        treasuryWallet = _treasuryWallet;
    }

    function distributeFees() external payable {
        uint256 amount = msg.value;
        uint256 toLiquidity = amount / 2; // 50%
        uint256 toTreasury = amount - toLiquidity; // remaining

        (bool successLiq, ) = liquidityWallet.call{value: toLiquidity}("");
        require(successLiq, "Liquidity transfer failed");
        (bool successTre, ) = treasuryWallet.call{value: toTreasury}("");
        require(successTre, "Treasury transfer failed");

        emit FeesDistributed(amount, toLiquidity, toTreasury);
    }

    receive() external payable {}
}