/** 
 * Make sure to check this console.logBytes32(keccak256(type(UniswapV2Pair).creationCode)); --> copy the output and paste it in the library --> hex""    ```Make sure to import UniswapV2Pair to run this```
*/
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Base_Test, console} from "./Base.t.sol";
import {UniswapV2Pair} from "src/uniswap-core/UniswapV2Pair.sol";
import 'lib/v2-periphery/contracts/libraries/UniswapV2Library.sol';
contract UniswapV2Router02 is Base_Test{
    address user1;
    address trader1;
    uint256 user1Pk;
    address[] path; // This is for swaps 

    function setUp() public override {
        Base_Test.setUp();
        (user1, user1Pk) = makeAddrAndKey('user1');
        trader1 = makeAddr('trader1');
        deal(address(weth), user1, 100 * 10 ** token1.decimals());
        deal(address(token1), user1, 100 * 10 ** token1.decimals());
        deal(address(token2), user1, 100 * 10 ** token2.decimals());

        deal(address(weth), trader1, 100 * 10 ** token1.decimals());
        deal(address(token1), trader1, 100 * 10 ** token1.decimals());
        deal(address(token2), trader1, 100 * 10 ** token2.decimals());
        vm.deal(trader1, 100 ether);
        vm.deal(user1, 100 ether);
    }


    modifier addWethLiquidity() {
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 5 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 1 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(user1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        _;
    }

    modifier addWethLiquidityUsingEth() {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountETHDesired = 5 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountETHMin = 1 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(user1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        uniswapV2Router02.addLiquidityETH{value: amountETHDesired}(address(token1), amountADesired, amountAMin, amountETHMin, user1, deadline);
        vm.stopPrank();
        _;
    }

    modifier addTokensIntoLiquidity {
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 50 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 30 ether;
        uint256 deadline = block.timestamp;

        vm.startPrank(user1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        token2.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(token2), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
        _;
    }
    function testConstructor() public {
        // Assert
        assertEq(uniswapV2Router02.WETH(), address(weth));
        assertEq(uniswapV2Router02.factory(), address(uniswapV2Factory));
        console.logBytes32(keccak256(type(UniswapV2Pair).creationCode));
    }

    function testReceive() public {
        // Arrange
        uint256 amountToSend = 1e18;
        vm.deal(address(weth), amountToSend);

        // Act
        vm.prank(address(weth));
        (bool ok, ) = address(uniswapV2Router02).call{value: amountToSend}("");

        // Assert
        assertEq(address(uniswapV2Router02).balance, amountToSend);
        assertTrue(ok);
    }

   function testReceiveRevertsFromNonWETH() public {
        // Arrange
        vm.deal(address(this), 1 ether);

        // Act, Assert
        vm.expectRevert(); // router should reject ETH from anyone else
        (bool ok, ) = address(uniswapV2Router02).call{value: 1 ether}("");
    }

    ///////////////////////////////////////
    ////// Add Liquidity Testing //////
    //////////////////////////////////////
    function testAddLiquidity() public {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 20 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 10 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(user1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        token2.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(token2), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        // Assert
        assertGt(uniswapV2Pair1.balanceOf(user1), 0);
    }

    function testAddLiquidityWithNewPair() public {
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 20 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 10 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(user1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        // Assert
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth));
        assertGt(UniswapV2Pair(lpTokenForThisPair).balanceOf(user1), 0);
    }

    function testAddLiquidityWithExistingPair() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 50 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 5 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        // Assert
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth));
        assertGt(UniswapV2Pair(lpTokenForThisPair).balanceOf(user1), 0);
    }

    function testAddLiquidityNotPossibleWithIncorrectAmountB() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 50 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 50 ether;
        uint256 deadline = block.timestamp;

        // Act, // Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_B_AMOUNT");
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
    }

    function testAddLiquidityWithDesiredAmountA() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountBDesired = 4 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountBMin = 1 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        // Assert
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth));
        assertGt(UniswapV2Pair(lpTokenForThisPair).balanceOf(user1), 0);
    }
    
    function testAddLiquidityNotPossibleWithIncorrectAmountA() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 55 ether;
        uint256 amountBDesired = 5 ether;
        uint256 amountAMin = 51 ether;
        uint256 amountBMin = 1 ether;
        uint256 deadline = block.timestamp;

        // Act, // Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_A_AMOUNT");
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
    }

    function testAddLiquidityRevertAfterDeadline() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 55 ether;
        uint256 amountBDesired = 5 ether;
        uint256 amountAMin = 51 ether;
        uint256 amountBMin = 1 ether;
        uint256 deadline = block.timestamp - 1 seconds; // just playing with deadline

        // Act, // Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        weth.approve(address(uniswapV2Router02), amountBDesired);
        vm.expectRevert("UniswapV2Router: EXPIRED");
        uniswapV2Router02.addLiquidity(address(token1), address(weth), amountADesired, amountBDesired, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
    }

    function testAddLiquidityETH() public {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountETHDesired = 5 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountETHMin = 1 ether;
        uint256 deadline = block.timestamp;

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        uniswapV2Router02.addLiquidityETH{value: amountETHDesired}(address(token1), amountADesired, amountAMin, amountETHMin, trader1, deadline);
        vm.stopPrank();

        // Assert
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth));
        assertGt(UniswapV2Pair(lpTokenForThisPair).balanceOf(trader1), 0);
    }

    function testAddLiquidityETHReturnBackExtraEth() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountETHDesired = 10 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountETHMin = 1 ether;
        uint256 deadline = block.timestamp;
        uint256 balanceOfTraderBefore = trader1.balance;

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        uniswapV2Router02.addLiquidityETH{value: amountETHDesired}(address(token1), amountADesired, amountAMin, amountETHMin, trader1, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfTraderAfter = trader1.balance;
        (uint256 reserveA, uint256 reserveB) = (50 ether, 5 ether); // I deposited liquidity in modifier i know this is magic number and this is bad practice
        uint amountEthRequired = UniswapV2Library.quote(amountADesired, reserveA, reserveB);

        assertEq(balanceOfTraderBefore, balanceOfTraderAfter + amountEthRequired);
    }

     function testAddLiquidityETHRevertIfWrongInputs() public addWethLiquidity {
        // Arrange
        uint256 amountADesired = 50 ether;
        uint256 amountETHDesired = 10 ether;
        uint256 amountAMin = 30 ether;
        uint256 amountETHMin = 8 ether;  // wrong
        uint256 deadline = block.timestamp;
        uint256 balanceOfTraderBefore = trader1.balance;

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountADesired);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_B_AMOUNT");
        uniswapV2Router02.addLiquidityETH{value: amountETHDesired}(address(token1), amountADesired, amountAMin, amountETHMin, trader1, deadline);
        vm.stopPrank();
    }

    ///////////////////////////////////////
    ////// Remove Liquidity Testing //////
    //////////////////////////////////////
    function testRemoveLiquidity() public addWethLiquidity {    
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 liquidityToRemove = (UniswapV2Pair(lpTokenForThisPair).balanceOf(user1)) / 2; // Half amount going to remove
        uint256 amountAMin = 20 ether;
        uint256 amountBMin = 2 ether;
        uint256 deadline = block.timestamp;
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        // Act
        vm.startPrank(user1);
        UniswapV2Pair(lpTokenForThisPair).approve(address(uniswapV2Router02), liquidityToRemove);
        uniswapV2Router02.removeLiquidity(address(token1), address(weth), liquidityToRemove, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }

    function testRemoveLiquidityRevertsIfWrongInputAmountA() public addWethLiquidity {    
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 liquidityToRemove = (UniswapV2Pair(lpTokenForThisPair).balanceOf(user1)) / 2; // Half amount going to remove
        uint256 amountAMin = 30 ether; // wrong you can have up to 25 check modifier
        uint256 amountBMin = 2 ether;
        uint256 deadline = block.timestamp;
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        // Act
        vm.startPrank(user1);
        UniswapV2Pair(lpTokenForThisPair).approve(address(uniswapV2Router02), liquidityToRemove);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_A_AMOUNT");
        uniswapV2Router02.removeLiquidity(address(token1), address(weth), liquidityToRemove, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
    }

     function testRemoveLiquidityRevertsIfWrongInputAmountB() public addWethLiquidity {    
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 liquidityToRemove = (UniswapV2Pair(lpTokenForThisPair).balanceOf(user1)) / 2; // Half amount going to remove
        uint256 amountAMin = 20 ether; 
        uint256 amountBMin = 3 ether; // wrong you can have up to 2.5 check modifier
        uint256 deadline = block.timestamp;
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        // Act
        vm.startPrank(user1);
        UniswapV2Pair(lpTokenForThisPair).approve(address(uniswapV2Router02), liquidityToRemove);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_B_AMOUNT");
        uniswapV2Router02.removeLiquidity(address(token1), address(weth), liquidityToRemove, amountAMin, amountBMin, user1, deadline);
        vm.stopPrank();
    }

    function testRemoveLiquidityWhenDepositedViaNativeTokenEthereum() public addWethLiquidityUsingEth{
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 liquidityToRemove = (UniswapV2Pair(lpTokenForThisPair).balanceOf(user1)) / 2; // Half amount going to remove
        uint256 amountAMin = 20 ether;
        uint256 amountEthMin = 2 ether;
        uint256 deadline = block.timestamp;
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        
        // Act
        vm.startPrank(user1);
        UniswapV2Pair(lpTokenForThisPair).approve(address(uniswapV2Router02), liquidityToRemove);
        uniswapV2Router02.removeLiquidityETH(address(token1), liquidityToRemove, amountAMin, amountEthMin, user1, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }

    function testRemoveLiquidityWithPermit() public addWethLiquidity {
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        uint256 nonce = UniswapV2Pair(lpTokenForThisPair).nonces(user1);
        bytes32 DOMAIN_SEPARATOR = UniswapV2Pair(lpTokenForThisPair).DOMAIN_SEPARATOR();
        bytes32 PERMIT_TYPEHASH = keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

        // Signing Process make sure to check PERMIT_TYPEHASH 
        bytes32 digest = keccak256(
            abi.encodePacked(
                '\x19\x01',
                DOMAIN_SEPARATOR,
                keccak256(abi.encode(PERMIT_TYPEHASH, user1, address(uniswapV2Router02), 8 ether, nonce, block.timestamp)) // Check Permit_typehash above // We have to create this 
            ) // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(user1Pk, digest);

            // Optional sanity checks (helpful while debugging):
        address recovered = ecrecover(digest, v, r, s);
        console.log("recovered:", recovered); // should equal user1
        console.log("user1:", user1); // should equal user1

        // Act
        vm.prank(user1);
        uniswapV2Router02.removeLiquidityWithPermit(address(token1), address(weth), 8 ether, 20 ether, 2 ether, user1, block.timestamp, false, v, r, s); // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }

    function testRemoveLiquidityEthWithPermit() public addWethLiquidityUsingEth {
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        uint256 nonce = UniswapV2Pair(lpTokenForThisPair).nonces(user1);
        bytes32 DOMAIN_SEPARATOR = UniswapV2Pair(lpTokenForThisPair).DOMAIN_SEPARATOR();
        bytes32 PERMIT_TYPEHASH = keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

        // Signing Process make sure to check PERMIT_TYPEHASH 
        bytes32 digest = keccak256(
            abi.encodePacked(
                '\x19\x01',
                DOMAIN_SEPARATOR,
                keccak256(abi.encode(PERMIT_TYPEHASH, user1, address(uniswapV2Router02), 8 ether, nonce, block.timestamp)) // Check Permit_typehash above // We have to create this 
            ) // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(user1Pk, digest);

        // Act
        vm.prank(user1);
        uniswapV2Router02.removeLiquidityETHWithPermit(address(token1), 8 ether, 20 ether, 2 ether, user1, block.timestamp, false, v, r, s); // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }

    function testRemoveLiquidityETHSupportingFeeOnTransferTokens() public addWethLiquidityUsingEth {
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 liquidityToRemove = (UniswapV2Pair(lpTokenForThisPair).balanceOf(user1)) / 2; // Half amount going to remove
        uint256 amountAMin = 20 ether;
        uint256 amountEthMin = 2 ether;
        uint256 deadline = block.timestamp;
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        
        // Act
        vm.startPrank(user1);
        UniswapV2Pair(lpTokenForThisPair).approve(address(uniswapV2Router02), liquidityToRemove);
        uniswapV2Router02.removeLiquidityETHSupportingFeeOnTransferTokens(address(token1), liquidityToRemove, amountAMin, amountEthMin, user1, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }

    function testRemoveLiquidityETHWithPermitSupportingFeeOnTransferTokens() public addWethLiquidityUsingEth {
        // Arrange
        address lpTokenForThisPair = UniswapV2Library.pairFor(address(uniswapV2Factory), address(token1), address(weth)); // lp token
        uint256 balanceOfToken1Before = token1.balanceOf(user1);
        uint256 nonce = UniswapV2Pair(lpTokenForThisPair).nonces(user1);
        bytes32 DOMAIN_SEPARATOR = UniswapV2Pair(lpTokenForThisPair).DOMAIN_SEPARATOR();
        bytes32 PERMIT_TYPEHASH = keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

        // Signing Process make sure to check PERMIT_TYPEHASH 
        bytes32 digest = keccak256(
            abi.encodePacked(
                '\x19\x01',
                DOMAIN_SEPARATOR,
                keccak256(abi.encode(PERMIT_TYPEHASH, user1, address(uniswapV2Router02), 8 ether, nonce, block.timestamp)) // Check Permit_typehash above // We have to create this 
            ) // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(user1Pk, digest);

        // Act
        vm.prank(user1);
        uniswapV2Router02.removeLiquidityETHWithPermitSupportingFeeOnTransferTokens(address(token1), 8 ether, 20 ether, 2 ether, user1, block.timestamp, false, v, r, s); // i know these are magic number but stack was too deep. So in order to run test we have to do --via-ir but in forge coverage i was not able to do --via-ir so i remove some local variables.

        // Assert
        uint256 balanceOfToken1After = token1.balanceOf(user1);
        assertGt(balanceOfToken1After, balanceOfToken1Before);
    }



    ////////////////////////////
    ////// Swaps Testing //////
    ///////////////////////////
    function testSwapExactTokensForTokens() public addWethLiquidity addTokensIntoLiquidity{
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether; // Make sure to check this in real swaps MEV bots manipulate price taking flash loans which can cause trouble for you
    
        path.push(address(token2));
        path.push(address(token1));
        path.push(address(weth));
        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token2.approve(address(uniswapV2Router02), amountIn);
        uniswapV2Router02.swapExactTokensForTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = weth.balanceOf(someXYZuser);
        assertGt(balanceOfsomeXYZuserAfterSwap, amountOutMin);
    }

     function testSwapExactTokensForTokensRevertsOnWrongOutput() public addWethLiquidity addTokensIntoLiquidity{
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 10 ether; // wrong for revert check
    
        path.push(address(token2));
        path.push(address(token1));
        path.push(address(weth));
        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token2.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert('UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT');
        uniswapV2Router02.swapExactTokensForTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapTokensForExactTokens() public addWethLiquidity addTokensIntoLiquidity{
        // Arrange
        uint256 amountOut = 1 ether;
        uint256 amountInMax = 20 ether;
    
        path.push(address(token2));
        path.push(address(token1));
        path.push(address(weth));
        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token2.approve(address(uniswapV2Router02), amountInMax);
        uniswapV2Router02.swapTokensForExactTokens(amountOut, amountInMax, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = weth.balanceOf(someXYZuser);
        assertEq(balanceOfsomeXYZuserAfterSwap, amountOut);
    }

    function testswapTokensForExactTokensRevertsOnWrongInput() public addWethLiquidity addTokensIntoLiquidity{
        // Arrange
        uint256 amountOut = 1 ether;
        uint256 amountInMax = 1 ether; // Wrong input for revert
    
        path.push(address(token2));
        path.push(address(token1));
        path.push(address(weth));
        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token2.approve(address(uniswapV2Router02), amountInMax);
        vm.expectRevert('UniswapV2Router: EXCESSIVE_INPUT_AMOUNT');
        uniswapV2Router02.swapTokensForExactTokens(amountOut, amountInMax, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactETHForTokens() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 5 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        uniswapV2Router02.swapExactETHForTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = token1.balanceOf(someXYZuser);
        assertGt(balanceOfsomeXYZuserAfterSwap, 0);
    }

    function testswapExactETHForTokensRevertsIfPathIsIncorrect() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 5 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        // path.push(address(weth));
        path.push(address(token1));
        path.push(address(weth)); // we are sending wrong path

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapExactETHForTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactETHForTokensRevertsIfOutputIsWrong() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 50 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Router02.swapExactETHForTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapTokensForExactETH() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 1 ether;
        uint256 amountInMax = 20 ether;
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountInMax);
        uniswapV2Router02.swapTokensForExactETH(amountOut, amountInMax, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = someXYZuser.balance;
        assertEq(balanceOfsomeXYZuserAfterSwap, amountOut);
    }

    function testswapTokensForExactETHReveretsInvalidPath() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 1 ether;
        uint256 amountInMax = 20 ether;
        
        path.push(address(weth));  // invalid path
        path.push(address(token1));
        // path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountInMax);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapTokensForExactETH(amountOut, amountInMax, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapTokensForExactETHReveretsIfWrongOutput() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 1 ether;
        uint256 amountInMax = 2 ether; // Wrong value given here according to liquidity
     
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountInMax);
        vm.expectRevert("UniswapV2Router: EXCESSIVE_INPUT_AMOUNT");
        uniswapV2Router02.swapTokensForExactETH(amountOut, amountInMax, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactTokensForETH() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether;
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        uniswapV2Router02.swapExactTokensForETH(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = someXYZuser.balance;
        assertGt(balanceOfsomeXYZuserAfterSwap, 0);
    }

    function testswapExactTokensForETHRevertsIfInvalidPath() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether;
        
        path.push(address(weth)); // invalid path
        path.push(address(token1));
        // path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapExactTokensForETH(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }

      function testswapExactTokensForETHRevertsIfInvalidAmount() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 10 ether; // Inavlid
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Router02.swapExactTokensForETH(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }
    
    function testswapETHForExactTokens() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 20 ether;
        uint256 amountOfEthYouWantToPay = 4 ether;
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        uniswapV2Router02.swapETHForExactTokens{value: amountOfEthYouWantToPay}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = token1.balanceOf(someXYZuser);
        assertEq(balanceOfsomeXYZuserAfterSwap, amountOut);
    }

    function testswapETHForExactTokensRevertIfInalidAmount() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 20 ether;
        uint256 amountOfEthYouWantToPay = 1 ether; // invalid amount
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: EXCESSIVE_INPUT_AMOUNT");
        uniswapV2Router02.swapETHForExactTokens{value: amountOfEthYouWantToPay}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapETHForExactTokensRevertIfInalidPath() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountOut = 20 ether;
        uint256 amountOfEthYouWantToPay = 5 ether; 
        
        path.push(address(token1)); // invalid path
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapETHForExactTokens{value: amountOfEthYouWantToPay}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testSwapExactTokensForTokensSupportingFeeOnTransferTokens() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether;
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        uniswapV2Router02.swapExactTokensForTokensSupportingFeeOnTransferTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = weth.balanceOf(someXYZuser);
        assertGt(balanceOfsomeXYZuserAfterSwap, 0);
    }

      function testSwapExactTokensForTokensSupportingFeeOnTransferTokensRevertsIfWrongInput() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 5 ether;
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Router02.swapExactTokensForTokensSupportingFeeOnTransferTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactETHForTokensSupportingFeeOnTransferTokens() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 5 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        uniswapV2Router02.swapExactETHForTokensSupportingFeeOnTransferTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = token1.balanceOf(someXYZuser);
        assertGt(balanceOfsomeXYZuserAfterSwap, 0);
    }

    function testswapExactETHForTokensSupportingFeeOnTransferTokensRevertsOnInvalidPath() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 5 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        // path.push(address(weth));
        path.push(address(token1)); // invalid path
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapExactETHForTokensSupportingFeeOnTransferTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

     function testswapExactETHForTokensSupportingFeeOnTransferTokensRevertsOnInvalidAmount() public addWethLiquidity {
        // Arrange
        uint256 amountOut = 50 ether;
        uint256 amountOfEtherYouWantToSwap = 1 ether;
        
        path.push(address(weth));
        path.push(address(token1));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Router02.swapExactETHForTokensSupportingFeeOnTransferTokens{value: amountOfEtherYouWantToSwap}(amountOut, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactTokensForETHSupportingFeeOnTransferTokens() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether;
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        uniswapV2Router02.swapExactTokensForETHSupportingFeeOnTransferTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();

        // Assert
        uint256 balanceOfsomeXYZuserAfterSwap = someXYZuser.balance;
        assertGt(balanceOfsomeXYZuserAfterSwap, 0);
    }

    function testswapExactTokensForETHSupportingFeeOnTransferTokensRevertsOnInvalidPath() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 1 ether;
        
        path.push(address(weth)); // Invalid path
        path.push(address(token1));
        // path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert("UniswapV2Router: INVALID_PATH");
        uniswapV2Router02.swapExactTokensForETHSupportingFeeOnTransferTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    function testswapExactTokensForETHSupportingFeeOnTransferTokensRevertsOnInvalidOutputAmount() public addWethLiquidityUsingEth {
        // Arrange
        uint256 amountIn = 20 ether;
        uint256 amountOutMin = 10 ether; // invalid amount
        
        path.push(address(token1));
        path.push(address(weth));

        uint256 deadline = block.timestamp;
        address someXYZuser = makeAddr("xyz"); // we will do swap and give tokens to him 

        // Act, Assert
        vm.startPrank(trader1);
        token1.approve(address(uniswapV2Router02), amountIn);
        vm.expectRevert("UniswapV2Router: INSUFFICIENT_OUTPUT_AMOUNT");
        uniswapV2Router02.swapExactTokensForETHSupportingFeeOnTransferTokens(amountIn, amountOutMin, path, someXYZuser, deadline);
        vm.stopPrank();
    }

    //////////////////////////////
    ////// Getters Testing //////
    /////////////////////////////
    function testQuote() public view {
        // Arrange
        uint256 amountA = 1000;
        uint256 reserveA = 5000;
        uint256 reserveB = 10000;

        // Act
        uint256 quoted = uniswapV2Router02.quote(amountA, reserveA, reserveB);

        // Assert
        uint256 expected = (amountA * reserveB) / reserveA;
        assertEq(quoted, expected, "Quote calculation mismatch");
    }

    function testGetAmountOut() public view {
        uint256 amountIn = 1000;
        uint256 reserveIn = 5000;
        uint256 reserveOut = 10000;

        uint256 expected = (amountIn * 997 * reserveOut) / (reserveIn * 1000 + amountIn * 997); // Uniswap Formula
        uint256 result = uniswapV2Router02.getAmountOut(amountIn, reserveIn, reserveOut);

        assertEq(result, expected, "Incorrect amountOut calculation");
    }

    function testGetAmountIn() public view {
        uint256 amountOut = 1000;
        uint256 reserveIn = 10000;
        uint256 reserveOut = 5000;

        uint256 expected = (reserveIn * amountOut * 1000) / ((reserveOut - amountOut) * 997) + 1;
        uint256 result = uniswapV2Router02.getAmountIn(amountOut, reserveIn, reserveOut);

        assertEq(result, expected, "Incorrect amountIn calculation");
    }
    
    function testGetAmountsOut() public addTokensIntoLiquidity {
        uint256 amountIn = 1 ether;

        path.push(address(token1));
        path.push(address(token2));

        uint256[] memory amounts = uniswapV2Router02.getAmountsOut(amountIn, path);

        assertEq(amounts.length, 2);
        assertGt(amounts[1], 0, "Expected nonzero output amount");
    }

    function testGetAmountsIn() public addTokensIntoLiquidity {
        uint256 amountOut = 1 ether;

        path.push(address(token1));
        path.push(address(token2));

        uint256[] memory amounts = uniswapV2Router02.getAmountsIn(amountOut, path);

        assertEq(amounts.length, 2);
        assertGt(amounts[0], 0, "Expected nonzero input amount");
    }

}