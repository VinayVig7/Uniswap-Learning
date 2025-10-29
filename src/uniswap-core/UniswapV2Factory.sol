pragma solidity ^0.8.0;

import './interfaces/IUniswapV2Factory.sol';
import './UniswapV2Pair.sol';

contract UniswapV2Factory is IUniswapV2Factory {
    address public feeTo;
    address public feeToSetter;

    mapping(address => mapping(address => address)) public getPair;
    address[] public allPairs;
    // bytes32 public constant INIT_CODE_PAIR_HASH = keccak256(type(UniswapV2Pair).creationCode);


    // event PairCreated(address indexed token0, address indexed token1, address pair, uint); // token0 is guaranteed to be strictly less than token1 by sort order.         --> In interface

    constructor(address _feeToSetter) public {
        feeToSetter = _feeToSetter;
    }

    function allPairsLength() external view returns (uint) {
        return allPairs.length;
    }

    function createPair(address tokenA, address tokenB) external returns (address pair) {
        require(tokenA != tokenB, 'UniswapV2: IDENTICAL_ADDRESSES');

        // tokenA < tokenB → compares the Ethereum addresses of the two tokens numerically.
        // This ensures No “duplicate” pairs like (DAI, WETH) and (WETH, DAI) — there’s only one pair.
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        require(token0 != address(0), 'UniswapV2: ZERO_ADDRESS');
        require(getPair[token0][token1] == address(0), 'UniswapV2: PAIR_EXISTS'); // single check is sufficient

        // type(UniswapV2Pair).creationCode gives you exactly that deployment bytecode at runtime. which further use by low level calls such as create or create2
        bytes memory bytecode = type(UniswapV2Pair).creationCode;
        bytes32 salt = keccak256(abi.encodePacked(token0, token1));
        assembly {
            // address CREATE2(uint256 value, uint256 offset, uint256 size, bytes32 salt)

            // bytecode is a bytes array in Solidity. The first 32 bytes store the length of the array. thats the reason of add
            // add(bytecode, 32) → skip the first 32 bytes to point to the actual contract bytecode.
            // mload(bytecode) → load the first 32 bytes at bytecode, which is the length of the bytecode. That’s why mload(bytecode) gives the size of the contract bytecode to pass to CREATE2.
            pair := create2(0, add(bytecode, 32), mload(bytecode), salt)
        }
        IUniswapV2Pair(pair).initialize(token0, token1);
        getPair[token0][token1] = pair;
        getPair[token1][token0] = pair; // populate mapping in the reverse direction
        allPairs.push(pair);
        emit PairCreated(token0, token1, pair, allPairs.length);
    }

    function setFeeTo(address _feeTo) external {
        require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
        feeTo = _feeTo;
    }

    function setFeeToSetter(address _feeToSetter) external {
        require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
        feeToSetter = _feeToSetter;
    }
}
