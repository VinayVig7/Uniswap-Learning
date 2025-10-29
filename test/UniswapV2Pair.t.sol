// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Base_Test} from "./Base.t.sol";
import {Math} from 'lib/v2-core/contracts/libraries/Math.sol';

contract UniswapV2Pair is Base_Test {
    address user1;
    function setUp() public override {
        Base_Test.setUp();
        user1 = makeAddr('user1');
    }

    modifier addingLiquidityAndMintingToIncreaseTotalSupply(){
        deal(address(token1), address(uniswapV2Pair1), 1000 * 10 ** token1.decimals());
        deal(address(token2), address(uniswapV2Pair1), 1000 * 10 ** token2.decimals());
        uniswapV2Pair1.mint(user1);
        _;
   }

    modifier addingMoreLiquidity(){
        token1.mint(10e18, address(uniswapV2Pair1)); // adding liquidity first
        token2.mint(10e18, address(uniswapV2Pair1)); // adding liquidity first
        _;
   }

    modifier transferingLpTokensForTesting {
        vm.prank(user1);
        uniswapV2Pair1.transfer(address(uniswapV2Pair1), 10e18);
        _;
    }

    //////////////////////////
    ///// UniswapV2Pair /////
    /////////////////////////
   function testOnlyFactoryCanInitializePair() public {
        // Arrange, Act, Assert
        vm.expectRevert('UniswapV2: FORBIDDEN');
        uniswapV2Pair1.initialize(address(token1), address(token2));
   }

   function testMintForTheFirstTimeWhenTotalSupplyIs0() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // Assert
        assertEq(uniswapV2Pair1.balanceOf(user1), uniswapV2Pair1.totalSupply() - uniswapV2Pair1.MINIMUM_LIQUIDITY());
   }

     function testMintWhenTotalSupplyIsMoreThenZero() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // Arrange
        address user2 = makeAddr('user2');
        // adding liquidity first
        uint256 addingLiquidityOfToken1ForMinting = 10 * 10 ** token1.decimals(); // 10 tokens
        uint256 addingLiquidityOfToken2ForMinting = 10 * 10 ** token1.decimals();
        token1.mint(addingLiquidityOfToken1ForMinting, address(uniswapV2Pair1)); // adding liquidity first
        token2.mint(addingLiquidityOfToken2ForMinting, address(uniswapV2Pair1)); // adding liquidity first

        (uint112 reserve0, uint112 reserve1,) = uniswapV2Pair1.getReserves();

        // Act
        uint256 expectedResult = Math.min(((addingLiquidityOfToken1ForMinting * uniswapV2Pair1.totalSupply()) / reserve0), ((addingLiquidityOfToken2ForMinting * uniswapV2Pair1.totalSupply()) / reserve1)); // Uniswap formula

        uint256 lpTokenAmount = uniswapV2Pair1.mint(user2);

        // Assert
        assertEq(lpTokenAmount, expectedResult);
   }

   function testMintIsNotPossibleWhenYouHaventProvideAnyLiquidity() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // Assert // You have to provide liquidity first in order to mint
        vm.expectRevert('UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
        uniswapV2Pair1.mint(user1);
   }

   function testMintWhenFeeIsOnByFactory() public addingLiquidityAndMintingToIncreaseTotalSupply addingMoreLiquidity {
        /**
         * That subtle _mintFee logic (only triggering when k grows from swap fees, not liquidity) is something even seasoned devs get wrong at first — so you’re definitely on the right track.
         * 
         * Even if you add imbalanced liquidity (like 10 ETH + 5 DAI), mint() corrects this to proportional minting using Math.min(...), so it does not inflate k unfairly.
          So _mintFee() sees rootK ≈ rootKLast → no fee minted.

          This means fees will be only given on swaps not when liquidity is removed or add. Sexy work by developers
         */
        // Arrange
        address feeReceiver = makeAddr("setFeeTo");

        // Act
        vm.prank(feeToSetter);
        uniswapV2Factory.setFeeTo(feeReceiver); // Fees is on now 

        uniswapV2Pair1.mint(user1);

        // Assert
        assertGt(uniswapV2Pair1.kLast(), 0);
   }

   function testBurn() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // Arrange
        vm.prank(user1);
        uniswapV2Pair1.transfer(address(uniswapV2Pair1), 10e18);

        // Act
        uniswapV2Pair1.burn(user1);

        // Assert
        assertGt(token1.balanceOf(user1), 0);
        assertGt(token2.balanceOf(user1), 0);
   }
    
     function testBurnWhenFeeOn() public addingLiquidityAndMintingToIncreaseTotalSupply transferingLpTokensForTesting {
        // Arrange
        address feeReceiver = makeAddr("setFeeTo");

        // Act
        vm.prank(feeToSetter);
        uniswapV2Factory.setFeeTo(feeReceiver); // Fees is on now 

        uniswapV2Pair1.burn(user1);

        // Assert
        assertGt(uniswapV2Pair1.kLast(), 0);
   }

   function testBurnNotPossibleWhenLpTokensAreNotTransfered() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // Arrange, act, assert
        vm.expectRevert("UniswapV2: INSUFFICIENT_LIQUIDITY_BURNED");
        uniswapV2Pair1.burn(user1);
   }

   function testSwap() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 1e18;
        uint256 amount1Out = 2e18;
        bytes memory data;

        // Act
        token1.mint(10e18, address(uniswapV2Pair1)); // i am just sending extra tokens that will be added in pool i am not calculating exact ratio yet
        uniswapV2Pair1.swap(amount0Out, amount1Out, user1, data);

        // Assert
        assertEq(token2.balanceOf(user1), amount1Out);
        assertEq(token1.balanceOf(user1), amount0Out);

        // Updating extra balance in reserve0 and resver1
        // Also testing sync because of extra balance
        uniswapV2Pair1.sync();
   }

   function testSwapIsNotPossibleWith0Amount() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 0;
        uint256 amount1Out = 0;
        bytes memory data;

        // Assert
        vm.expectRevert("UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Pair1.swap(amount0Out, amount1Out, user1, data);
   }

   function testSwapAmountShouldBeLessThenLiquidity() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 100000e18;  // liquidity is only 1000e18
        uint256 amount1Out = 0;
        bytes memory data;

        // Assert
        vm.expectRevert("UniswapV2: INSUFFICIENT_LIQUIDITY");
        uniswapV2Pair1.swap(amount0Out, amount1Out, user1, data);
   }

    function testSwapNotPossibleIfYouTryToChangeTheValueOfK() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 100e18;  // taking more
        uint256 amount1Out = 0;
        bytes memory data;

        // act
        token1.mint(10e18, address(uniswapV2Pair1)); // adding only 10 token

        // Assert
        vm.expectRevert("UniswapV2: K");
        uniswapV2Pair1.swap(amount0Out, amount1Out, user1, data);
   }

   function testSwapNotPossibleIfYouTryToTakeOutMoreAmountOfTokenThenProviding() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 100e18; 
        uint256 amount1Out = 0;
        bytes memory data;

        // Assert
        vm.expectRevert("UniswapV2: INSUFFICIENT_INPUT_AMOUNT");
        uniswapV2Pair1.swap(amount0Out, amount1Out, user1, data);
   }

   function testSwapNotPossibleWithInvalidAddress() public addingLiquidityAndMintingToIncreaseTotalSupply {
        // arrange
        uint256 amount0Out = 1e18; 
        uint256 amount1Out = 0;
        address invalid = address(token1);
        bytes memory data;

        // Act
        token1.mint(10e18, address(uniswapV2Pair1)); // adding only 10 token

        // Assert
        vm.expectRevert("UniswapV2: INVALID_TO");
        uniswapV2Pair1.swap(amount0Out, amount1Out, invalid, data);
   }

   function testSkim() public addingLiquidityAndMintingToIncreaseTotalSupply addingMoreLiquidity {
        // Arrange
        address takerFreeMoney = makeAddr("freeMoney");

        // Act
        // More liquidity is added and not updated yet usally MEV bots do these type of shits
        uniswapV2Pair1.skim(takerFreeMoney);

        // Assert
        assertGt(token1.balanceOf(takerFreeMoney), 0);
        assertGt(token2.balanceOf(takerFreeMoney), 0);
   }
}