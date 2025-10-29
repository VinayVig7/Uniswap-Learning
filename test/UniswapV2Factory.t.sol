// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Base_Test} from "./Base.t.sol";

contract UniswapV2Factory is Base_Test {

    function setUp() public override {
        Base_Test.setUp();
    }

    /////////////////////////
    /// UniswapV2Factory ///
    ////////////////////////
    function testAllPairLength() public view {
        // Arrange
        uint256 length = uniswapV2Factory.allPairsLength();

        // Act, Assert
        // We created exactly one pair for now
        assertEq(length, 1);
    }

    function testSameTokensCantBePaired() public {
        // Arrange, Act, Assert
        vm.expectRevert('UniswapV2: IDENTICAL_ADDRESSES');
        uniswapV2Factory.createPair(address(token1), address(token1));
    }

    function testZeroAddressTokenIsNotAllowed() public {
        // Arrange
        address token0 = address(0);

        // Act, Assert
        vm.expectRevert('UniswapV2: ZERO_ADDRESS');
        uniswapV2Factory.createPair(token0, address(token1));
    }

    function testExistedTokenPairCantBeAddedTwice() public {
        // Arrange, Act, Assert
        vm.expectRevert('UniswapV2: PAIR_EXISTS');
        uniswapV2Factory.createPair(address(token1), address(token2));
    }

    function testOnlyFeeSetterCanSetFees() public {
        // Arrange
        address attacker = makeAddr('attacker');

        // Act, Assert
        vm.prank(attacker);
        vm.expectRevert('UniswapV2: FORBIDDEN');
        uniswapV2Factory.setFeeTo(attacker);
    }

    function testSetFeeTo() public {
        // Arrange
        address setFeeTo = makeAddr("setFeeTo");

        // Act
        vm.prank(feeToSetter);
        uniswapV2Factory.setFeeTo(setFeeTo);

        // Assert
        assertEq(setFeeTo, uniswapV2Factory.feeTo());
    }

     function testOnlyFeeSetterCanChangeFeeSetterTo() public {
        // Arrange
        address attacker = makeAddr('attacker');

        // Act, Assert
        vm.prank(attacker);
        vm.expectRevert('UniswapV2: FORBIDDEN');
        uniswapV2Factory.setFeeToSetter(attacker);
    }

    function testSetFeeToSetter() public {
        // Arrange
        address setFeeTo = makeAddr("setFeeTo");

        // Act
        vm.prank(feeToSetter);
        uniswapV2Factory.setFeeToSetter(setFeeTo);

        // Assert
        assertEq(setFeeTo, uniswapV2Factory.feeToSetter());
    }
}