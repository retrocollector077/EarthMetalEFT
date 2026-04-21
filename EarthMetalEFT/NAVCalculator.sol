// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "./ElementVault.sol";
import "./ElementOracleRouter.sol";
import "./E33Token.sol";

contract NAVCalculator {
    ElementVault public vault;
    ElementOracleRouter public router;
    E33Token public token;

    constructor(
        address vaultAddr,
        address routerAddr,
        address tokenAddr
    ) {
        vault = ElementVault(vaultAddr);
        router = ElementOracleRouter(routerAddr);
        token = E33Token(tokenAddr);
    }

    function computeNAV() public view returns (uint256 nav) {
        uint256 totalValueUSD = 0;
        uint256 batchCount = vault.nextBatchId();

        for (uint256 i = 0; i < batchCount; i++) {
            (
                uint8 elementId,
                uint256 grams,
                ,
                ,
                ,
                bool exists
            ) = vault.batches(i);

            if (exists) {
                uint256 pricePerGram = router.elementPriceUSD(elementId);
                // pricePerGram is scaled by 1e8, grams are raw
                // To get USD value: (pricePerGram * grams) / 1e8
                totalValueUSD += (pricePerGram * grams) / 1e8;
            }
        }

        uint256 supply = token.totalSupply();
        if (supply == 0) return 0;

        // NAV per token: total USD value / total supply
        return totalValueUSD * 1e18 / supply; // scaled to 1e18 for precision
    }
}