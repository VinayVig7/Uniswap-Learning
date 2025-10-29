// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {UniswapV2Pair} from "./UniswapV2Pair.sol";

library UniswapV2PairCreationCode{
    function uniswapV2PairCreationCode() public pure returns (bytes32) {
        return keccak256(type(UniswapV2Pair).creationCode);
    }
}