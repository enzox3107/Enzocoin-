// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract EnzoCoin is ERC20, Ownable {
    // 10 000 ENZO. Constante: tiene que ser compile-time, así que usamos
    // 10**18 directamente (acepta que el cap depende del decimals() default).
    uint256 public constant MAX_SUPPLY = 10_000 * 10 ** 18;

    error EnzoCoinSupplyCapExceeded(uint256 cap, uint256 attemptedSupply);

    constructor()
        ERC20("EnzoCoin", "ENZO")
        Ownable(msg.sender)
    {
        // SECURITY: el deployer recibe TODA la supply inicial Y es owner.
        // Quien despliega controla emisión futura (mint) y el 100% de los tokens.
        _mint(msg.sender, 1000 * 10 ** decimals());
    }

    // SECURITY: emisión con cap duro (MAX_SUPPLY). El owner sigue siendo un
    // punto de confianza único, pero ya no puede diluir más allá del techo.
    function mint(address to, uint256 amount) external onlyOwner {
        uint256 newSupply = totalSupply() + amount;
        if (newSupply > MAX_SUPPLY) {
            revert EnzoCoinSupplyCapExceeded(MAX_SUPPLY, newSupply);
        }
        _mint(to, amount);
    }
}
