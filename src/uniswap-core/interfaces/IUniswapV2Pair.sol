pragma solidity ^0.8.0;

interface IUniswapV2Pair {
    event Approval(address indexed owner, address indexed spender, uint value);
    event Transfer(address indexed from, address indexed to, uint value);

    function name() external pure returns (string memory);
    function symbol() external pure returns (string memory);
    function decimals() external pure returns (uint8);
    function totalSupply() external view returns (uint);
    function balanceOf(address owner) external view returns (uint);
    function allowance(address owner, address spender) external view returns (uint);

    function approve(address spender, uint value) external returns (bool);
    function transfer(address to, uint value) external returns (bool);
    function transferFrom(address from, address to, uint value) external returns (bool);

    function DOMAIN_SEPARATOR() external view returns (bytes32);
    function PERMIT_TYPEHASH() external pure returns (bytes32);
    function nonces(address owner) external view returns (uint);

    function permit(address owner, address spender, uint value, uint deadline, uint8 v, bytes32 r, bytes32 s) external;

    event Mint(address indexed sender, uint amount0, uint amount1);
    event Burn(address indexed sender, uint amount0, uint amount1, address indexed to);
    event Swap(
        address indexed sender,
        uint amount0In,
        uint amount1In,
        uint amount0Out,
        uint amount1Out,
        address indexed to
    );
    event Sync(uint112 reserve0, uint112 reserve1);

    function MINIMUM_LIQUIDITY() external pure returns (uint); // Returns 1000 for all pairs. See Minimum Liquidity.
    function factory() external view returns (address); // Returns the factory address.
    function token0() external view returns (address); // Returns the address of the pair token with the lower sort order.
    function token1() external view returns (address); // Returns the address of the pair token with the higher sort order.
    function getReserves() external view returns (uint112 reserve0, uint112 reserve1, uint32 blockTimestampLast); // Returns the reserves of token0 and token1 used to price trades and distribute liquidity. See Pricing. Also returns the block.timestamp (mod 2**32) of the last block during which an interaction occurred for the pair.

    /**
    (TWAP = (price0CumulativeLastt2 - price0CumulativeLastt1) / t2 - t1
    */
    function price0CumulativeLast() external view returns (uint); //price0CumulativeLast() → running total of price₀ × time. Used to build decentralized price oracles (TWAP)

    // Same as above
    function price1CumulativeLast() external view returns (uint);
    function kLast() external view returns (uint); // Returns the product of the reserves as of the most recent liquidity event.

    function mint(address to) external returns (uint liquidity); // Creates pool tokens.
    function burn(address to) external returns (uint amount0, uint amount1); // Destroys pool tokens.
    function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external; // Swaps tokens. For regular swaps, data.length must be 0.
    function skim(address to) external; // skim() sends any excess tokens in the pair contract to the specified address (to). “If someone accidentally sent tokens directly to this contract and didn’t go through the swap/mint/burn logic — clean that up.”
    function sync() external; // sync() updates the recorded reserves (reserve0 and reserve1) to match the actual token balances in the contract. People will never use this they will always use skim to get free money 

    function initialize(address, address) external;
}
