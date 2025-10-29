// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract ERC20Mock is ERC20 {
    receive() external payable {
        _mint(msg.sender, msg.value);          // This is for IWeth
    }
    fallback() external payable {
        _mint(msg.sender, msg.value);          // This is for IWeth
    }
    constructor() ERC20("Mock ERC20", "ME") {}

    function mint(uint256 amount, address to) external {
        _mint(to, amount);
    }

    function burn(uint256 amount, address from) external {
        _burn(from, amount);
    }

    // add this to be excluded from coverage report
    function test() public {}

    function withdraw(uint256 amount) public {                         // for IWETH
        _burn(msg.sender, amount);
        (bool ok,) = msg.sender.call{value: amount}("");
        if(!ok) {
            revert();
        }
    }
}
