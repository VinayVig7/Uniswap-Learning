// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "./mocks/ERC20Mock.sol";
import {UniswapV2Factory} from "src/uniswap-core/UniswapV2Factory.sol";
import {UniswapV2Pair} from "src/uniswap-core/UniswapV2Pair.sol";
import {UniswapV2Router02} from "src/uniswap-periphery/UniswapV2Router02.sol";

abstract contract Base_Test is Test {
    UniswapV2Factory uniswapV2Factory;
    UniswapV2Pair uniswapV2Pair1;
    ERC20Mock token1;
    ERC20Mock token2;
    ERC20Mock weth;
    UniswapV2Router02 uniswapV2Router02;

    address feeToSetter = makeAddr("feeToSetter");

    function setUp() public virtual {
        uniswapV2Factory = new UniswapV2Factory(feeToSetter);
        token1 = new ERC20Mock();
        token2 = new ERC20Mock();
        weth = new ERC20Mock();

        uniswapV2Pair1 = UniswapV2Pair(uniswapV2Factory.createPair(address(token1), address(token2)));
        uniswapV2Router02 = new UniswapV2Router02(address(uniswapV2Factory), address(weth));
    }
}