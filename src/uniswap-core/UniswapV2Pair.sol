pragma solidity ^0.8.0;

import './interfaces/IUniswapV2Pair.sol';
import 'lib/v2-core/contracts/UniswapV2ERC20.sol';
import 'lib/v2-core/contracts/libraries/Math.sol';
import 'lib/v2-core/contracts/libraries/UQ112x112.sol';
import 'lib/v2-core/contracts/interfaces/IERC20.sol';
import './interfaces/IUniswapV2Factory.sol';
import 'lib/v2-core/contracts/interfaces/IUniswapV2Callee.sol';

contract UniswapV2Pair is UniswapV2ERC20 {
    using SafeMath  for uint; // done checking
    using UQ112x112 for uint224; // done checking this is for precision

    uint public constant MINIMUM_LIQUIDITY = 10**3;
    bytes4 private constant SELECTOR = bytes4(keccak256(bytes('transfer(address,uint256)'))); // same as cast sig "transfer(address,uint256)"

    address public factory; // Responsible for pools
    address public token0;
    address public token1;

    uint112 private reserve0;           // uses single storage slot, accessible via getReserves // Thanks for reminding
    uint112 private reserve1;           // uses single storage slot, accessible via getReserves // Thanks for reminding
    uint32  private blockTimestampLast; // uses single storage slot, accessible via getReserves // Thanks for reminding

    uint public price0CumulativeLast; // Used to build decentralized price oracles (TWAP)
    uint public price1CumulativeLast; // Used to build decentralized price oracles (TWAP)
    uint public kLast; // reserve0 * reserve1, as of immediately after the most recent liquidity event // Only used for protocol fee minting (_mintFee)

    uint private unlocked = 1;
    modifier lock() {
        require(unlocked == 1, 'UniswapV2: LOCKED');
        unlocked = 0;
        _;
        unlocked = 1;
    }

    function getReserves() public view returns (uint112 _reserve0, uint112 _reserve1, uint32 _blockTimestampLast) {
        _reserve0 = reserve0;
        _reserve1 = reserve1;
        _blockTimestampLast = blockTimestampLast;
    } // Done checking

    function _safeTransfer(address token, address to, uint value) private {
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(SELECTOR, to, value));
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'UniswapV2: TRANSFER_FAILED'); // Some older tokens don’t return anything (data.length == 0) like usdt on ethereum.  new tokens returns bool value so  abi.decode(data, (bool)))
    }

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

    constructor() public {
        factory = msg.sender; // Factory will create this pair using assembly 
    }

    // called once by the factory at time of deployment
    function initialize(address _token0, address _token1) external {
        require(msg.sender == factory, 'UniswapV2: FORBIDDEN'); // sufficient check
        token0 = _token0;
        token1 = _token1;
    }

    // update reserves and, on the first call per block, price accumulators
    function _update(uint balance0, uint balance1, uint112 _reserve0, uint112 _reserve1) private {
        require(balance0 <= type(uint112).max && balance1 <= type(uint112).max, 'UniswapV2: OVERFLOW'); // here uint112(-1) will be uint112 highest value underflow scenario in old solidity versions
        uint32 blockTimestamp = uint32(block.timestamp % 2**32); // block.timestamp → current block’s timestamp (seconds since Unix epoch),     % 2**32 → take the remainder modulo 2³²   The result is a 32-bit timestamp that wraps around every ~136 years (2^32 seconds).  Effectively, it wraps the timestamp if it ever exceeds 2³² seconds (which won’t happen for a long time, ~136 years from 1970)
        uint32 timeElapsed = blockTimestamp - blockTimestampLast; // overflow is desired
        if (timeElapsed > 0 && _reserve0 != 0 && _reserve1 != 0) {
            // * never overflows, and + overflow is desired
            price0CumulativeLast += uint(UQ112x112.encode(_reserve1).uqdiv(_reserve0)) * timeElapsed;
            price1CumulativeLast += uint(UQ112x112.encode(_reserve0).uqdiv(_reserve1)) * timeElapsed;
        }
        reserve0 = uint112(balance0);
        reserve1 = uint112(balance1);
        blockTimestampLast = blockTimestamp;
        emit Sync(reserve0, reserve1);
    } // Understood 

    // if fee is on, mint liquidity equivalent to 1/6th of the growth in sqrt(k)
    function _mintFee(uint112 _reserve0, uint112 _reserve1) private returns (bool feeOn) {
        address feeTo = IUniswapV2Factory(factory).feeTo(); // understood
        feeOn = feeTo != address(0); // understood
        uint _kLast = kLast; // gas savings
        if (feeOn) {
            if (_kLast != 0) {
                uint rootK = Math.sqrt(uint(_reserve0).mul(_reserve1));
                uint rootKLast = Math.sqrt(_kLast);
                if (rootK > rootKLast) {
                    uint numerator = totalSupply.mul(rootK.sub(rootKLast));
                    uint denominator = rootK.mul(5).add(rootKLast);
                    uint liquidity = numerator / denominator;
                    if (liquidity > 0) _mint(feeTo, liquidity);
                } // 1/6 factor (~16.67%)
            }
        } else if (_kLast != 0) {
            kLast = 0; // If the protocol disables fees, any previous value of kLast is stale — it could otherwise incorrectly trigger fee calculations later // Setting it to 0 resets the snapshot safely
        }
    } // Understood     

    // this low-level function should be called from a contract which performs important safety checks
    function mint(address to) external lock returns (uint liquidity) {
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
        // When a liquidity provider adds liquidity, they first transfer tokens to the pair contract before calling mint().
        uint balance0 = IERC20(token0).balanceOf(address(this)); // The pair contract’s live balances (balance0, balance1) already include those newly sent tokens.
        uint balance1 = IERC20(token1).balanceOf(address(this)); // The pair contract’s live balances (balance0, balance1) already include those newly sent tokens.
        uint amount0 = balance0.sub(_reserve0); // But the stored reserves (_reserve0, _reserve1) still reflect the previous state (from before this new liquidity).
        uint amount1 = balance1.sub(_reserve1); // But the stored reserves (_reserve0, _reserve1) still reflect the previous state (from before this new liquidity).

        bool feeOn = _mintFee(_reserve0, _reserve1);
        uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
        if (_totalSupply == 0) {
            liquidity = Math.sqrt(amount0.mul(amount1)).sub(MINIMUM_LIQUIDITY);
           _mint(address(0), MINIMUM_LIQUIDITY); // permanently lock the first MINIMUM_LIQUIDITY tokens // They permanently lock a small amount of LP tokens so the pool can never be fully drained to zero. // To prevent - A malicious user could remove 100% of liquidity and cause rounding errors or division by zero later
        } else {
            /**
             *  _reserve0 = 1000 DAI
                _reserve1 = 1 ETH
                _totalSupply = 100 LP tokens

                lp provider:
                amount0 = 100 DAI
                amount1 = 0.1 ETH

                liquidity = min(100 * 100 / 1000, 0.1 * 100 / 1)
                = min(10, 10)
                = 10 LP tokens
             */
            liquidity = Math.min(amount0.mul(_totalSupply) / _reserve0, amount1.mul(_totalSupply) / _reserve1); // Most frontends (like Uniswap’s UI, PancakeSwap, etc.) calculate the correct ratio off-chain and send your tokens in perfect proportion — so overpayment doesn’t normally happen unless you manually interact with the contract.
        }
        require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
        _mint(to, liquidity); // understood

        _update(balance0, balance1, _reserve0, _reserve1);
        if (feeOn) kLast = uint(reserve0).mul(reserve1); // reserve0 and reserve1 are up-to-date
        emit Mint(msg.sender, amount0, amount1);
    }

    // this low-level function should be called from a contract which performs important safety checks
    function burn(address to) external lock returns (uint amount0, uint amount1) {
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
        address _token0 = token0;                                // gas savings
        address _token1 = token1;                                // gas savings
        uint balance0 = IERC20(_token0).balanceOf(address(this));
        uint balance1 = IERC20(_token1).balanceOf(address(this));
        uint liquidity = balanceOf[address(this)]; // Because when you (the liquidity provider) want to remove liquidity, you first transfer your LP tokens to the pair contract.

        bool feeOn = _mintFee(_reserve0, _reserve1); // what a beauty guys check _mintFee functionallity it will not mint fees

        /**
         *  balance0 = 1100 DAI
            balance1 = 1.1 ETH
            _totalSupply = 100 LP tokens
            liquidity = 10 LP tokens being burned

            amount0 = 10 * 1100 / 100 = 110 DAI
            amount1 = 10 * 1.1 / 100 = 0.11 ETH
         */
        uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
        amount0 = liquidity.mul(balance0) / _totalSupply; // using balances ensures pro-rata distribution
        amount1 = liquidity.mul(balance1) / _totalSupply; // using balances ensures pro-rata distribution
        require(amount0 > 0 && amount1 > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_BURNED');
        _burn(address(this), liquidity);
        _safeTransfer(_token0, to, amount0);
        _safeTransfer(_token1, to, amount1);
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));

        _update(balance0, balance1, _reserve0, _reserve1);
        if (feeOn) kLast = uint(reserve0).mul(reserve1); // reserve0 and reserve1 are up-to-date
        emit Burn(msg.sender, amount0, amount1, to);
    } // understood

    // this low-level function should be called from a contract which performs important safety checks
    /**
     * If you do a swap, you’re just exchanging one token for another.
        The pool must maintain x * y = k

        As traders swap between tokens, the product of the two reserves (k) must remain constant — unless liquidity is added or removed.
     */
    function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
        require(amount0Out > 0 || amount1Out > 0, 'UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT');
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
        require(amount0Out < _reserve0 && amount1Out < _reserve1, 'UniswapV2: INSUFFICIENT_LIQUIDITY');

        uint balance0;
        uint balance1;
        { // scope for _token{0,1}, avoids stack too deep errors
        address _token0 = token0;
        address _token1 = token1;
        require(to != _token0 && to != _token1, 'UniswapV2: INVALID_TO');
        if (amount0Out > 0) _safeTransfer(_token0, to, amount0Out); // optimistically transfer tokens
        if (amount1Out > 0) _safeTransfer(_token1, to, amount1Out); // optimistically transfer tokens

        // I am not testing this in test file but this is easy you have to create contract where you have to pay back too
        if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data); // A flash swap is when you borrow tokens from the pool without providing the input upfront, as long as you return them (plus fees) in the same transaction. // data = optional bytes parameter — if it’s non-empty, it signals a flash swap. If data is empty → normal swap, no callback.
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));
        }
        // _reserve0 - amount0Out = what the contract would have left if no tokens were sent in. // If balance0 > (_reserve0 - amount0Out), the difference is how much token0 the user actually provided.
        uint amount0In = balance0 > _reserve0 - amount0Out ? balance0 - (_reserve0 - amount0Out) : 0;
        uint amount1In = balance1 > _reserve1 - amount1Out ? balance1 - (_reserve1 - amount1Out) : 0;
        require(amount0In > 0 || amount1In > 0, 'UniswapV2: INSUFFICIENT_INPUT_AMOUNT');
        { // scope for reserve{0,1}Adjusted, avoids stack too deep errors
            // Uniswap charges a 0.3% fee on the input amount.
            // Calculation uses multiplying by 1000 to avoid floating point:
            // Fee = 0.3% = 3 / 1000
        uint balance0Adjusted = balance0.mul(1000).sub(amount0In.mul(3));
        /**
         *  balance1 = 100 ETH
            amount1In = 10 ETH

            balance1Adjusted = 100 * 1000 - 10 * 3
                  = 100000 - 30
                  = 99970
            
            Adjusted balance = 100 ETH - 0.03 ETH = 99.97 ETH
            In code: represented as 99970 / 1000 = 99.97 ETH
         */
        uint balance1Adjusted = balance1.mul(1000).sub(amount1In.mul(3));  // balance1Adjusted = balance1 * 1000 - amount1In * 3 // Subtract amount1In * 3 → remove the 0.3% fee portion of the input token.

        // _reserve0 * _reserve1 = original k (constant product).
        // After the swap, the adjusted balances (after fee) must satisfy:
        require(balance0Adjusted.mul(balance1Adjusted) >= uint(_reserve0).mul(_reserve1).mul(1000**2), 'UniswapV2: K'); // 1000**2 → scaling factor because we multiplied balances by 1000 to handle the 0.3% fee in integer math.
        }

        _update(balance0, balance1, _reserve0, _reserve1);
        emit Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
    } // understood 

    // force balances to match reserves // This is lottery for MEV bots
    function skim(address to) external lock {
        address _token0 = token0; // gas savings
        address _token1 = token1; // gas savings
        _safeTransfer(_token0, to, IERC20(_token0).balanceOf(address(this)).sub(reserve0));
        _safeTransfer(_token1, to, IERC20(_token1).balanceOf(address(this)).sub(reserve1));
    }

    // force reserves to match balances
    function sync() external lock { 
        _update(IERC20(token0).balanceOf(address(this)), IERC20(token1).balanceOf(address(this)), reserve0, reserve1);
    }


    // Added because of upgrade 
    // function transferFrom(address from, address to, uint value)
    // public
    // override(IUniswapV2Pair, UniswapV2ERC20)
    // returns (bool)
    // {
    //     return super.transferFrom(from, to, value);
    // }

}
