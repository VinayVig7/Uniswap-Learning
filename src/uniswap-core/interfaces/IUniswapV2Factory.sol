/**
 *  Each blockchain (Ethereum mainnet, Arbitrum, Optimism, BSC, Polygon…) needs its own factory deployment.

    This is because smart contracts are chain-specific: contract addresses, token addresses, and state exist only on the chain where they’re deployed.

    You can’t have a single factory manage pairs across multiple chains — the EVM can’t “see” contracts on another chain.
 */

pragma solidity ^0.8.0;

interface IUniswapV2Factory {
    event PairCreated(address indexed token0, address indexed token1, address pair, uint);

    /**
     *  feeTo is the recipient of the protocol’s share (if enabled, usually 0.05% of each trade).

        Only the feeToSetter can change it by calling setFeeTo(address).

        If feeTo is address(0), no protocol fees are collected — LPs still get their normal fees.

        It’s a simple but powerful mechanism controlled by governance
     */
    function feeTo() external view returns (address);

    /** The address allowed to change feeTo. (Governance)*/
    function feeToSetter() external view returns (address);

    /**
     * Returns the address of the pair for tokenA and tokenB, if it has been created, else 
     * address(0)(0x0000000000000000000000000000000000000000).
     */
    function getPair(address tokenA, address tokenB) external view returns (address pair);

    /**
     *  allPairs is a dynamic array that stores the addresses of all Uniswap pairs created by this factory.
        Every time you call createPair, the new pair address is pushed into this array:

        Returns the address of the nth pair (0-indexed) created through the factory, or 
        address(0) (0x0000000000000000000000000000000000000000) if not enough pairs have been created yet.
     */
    function allPairs(uint) external view returns (address pair);

    /**Returns the total number of pairs created through the factory so far. */
    function allPairsLength() external view returns (uint);

    /**
     *  Creates a pair for tokenA and tokenB if one doesn't exist already.

        tokenA and tokenB are interchangeable.
        Emits PairCreated.
     */
    function createPair(address tokenA, address tokenB) external returns (address pair);

    function setFeeTo(address) external;
    function setFeeToSetter(address) external;
}
