// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;



import "forge-std/Test.sol";
// import Foundry's invariant testing utilities
import "forge-std/StdInvariant.sol";

import "../src/PablitoSwapLP.sol";
import "../src/MockERC20.sol";
import "./PablitoSwapLPHandler.sol";



// StdInvariant > its mechanics indicates which contracts go to invariant testing
contract PablitoSwapLPInvariantTest is StdInvariant, Test {

    MockERC20 public tokenA;
    MockERC20 public tokenB;
    PablitoSwapLP public calc;
    PablitoSwapLPHandler public handler;


    function setUp() public {

        tokenA = new MockERC20();       // create fake token A
        tokenB = new MockERC20();       // create fake token B

        calc = new PablitoSwapLP(address(tokenA), address(tokenB));                      // add data from constructor for tests

        handler = new PablitoSwapLPHandler(calc, tokenA, tokenB);

        // this contract is target for random call
        targetContract(address(handler));

    }


    // does the PablitoSwapLP contract hold at least the amount of tokens recorded in its reserves?
    function invariant_tokenBalancesReserves() public view {

        assertGe(tokenA.balanceOf(address(calc)), calc.reserveA());
        assertGe(tokenB.balanceOf(address(calc)), calc.reserveB());

    }


    // does totalLiquidity always equal the sum of all users with LP?
    function invariant_totalLiquidityMatchesUserLiquidity() public view {

        uint256 totalUserLiquidity =
            calc.userLiquidity(handler.Degen1()) +
            calc.userLiquidity(handler.Degen2()) +
            calc.userLiquidity(handler.Degen3()) +
            calc.userLiquidity(handler.Degen4());

        assertEq(calc.totalLiquidity(), totalUserLiquidity);

    }


    // are both reserves always zero or both non-zero?
    function invariant_reservesAreZeroTogether() public view {

        assertEq(calc.reserveA() == 0, calc.reserveB() == 0);

    }


    // can any user own more liquidity than the entire pool?
    function invariant_userLiquidityNeverExceedsTotal() public view {

        assertLe(calc.userLiquidity(handler.Degen1()), calc.totalLiquidity());
        assertLe(calc.userLiquidity(handler.Degen2()), calc.totalLiquidity());
        assertLe(calc.userLiquidity(handler.Degen3()), calc.totalLiquidity());
        assertLe(calc.userLiquidity(handler.Degen4()), calc.totalLiquidity());

    }


    // does a empty pool always have zero reserves?
    function invariant_emptyPoolHasNoLiquidity() public view {

        if (calc.totalLiquidity() == 0) {

            assertEq(calc.reserveA(), 0);
            assertEq(calc.reserveB(), 0);

        }

    }


    // did K after swap stay the same or increase?
    function invariant_swapDoesNotDecreaseK() public view {
    
        if (handler.hasExecutedSwap()) {
            assertGe(handler.lastSwapKAfter(), handler.lastSwapKBefore());
            
        }

    }


    // total liquidity is the same or decreased?
    function invariant_removeLiquidityTotalLiqCondition() public view {
    
        assertLe(handler.totalLiquidityAfter(), handler.totalLiquidityBefore()); 

    }


    // could user drain pool on the minus?
    function invariant_swapDoesNotDrainPool() public view {
    
        if (handler.hasExecutedSwap()) {
            assertGt(handler.reserveAAfter(), 0);
            assertGt(handler.reserveBAfter(), 0);

        }

    }


    // could user remove more LP tokens than have?
    function invariant_removeLiquidityCannotExceedUserShares() public view {
    
        assertLe(handler.lastLiquidity(), handler.userLiquidity());

    }


    // does the user receive correct token amounts when removing liquidity?
    function invariant_removeLiquidityPayoutIsCorrect() public view {

        if (handler.hasExecutedRemoveLiquidity()) {

            uint256 expectedA = (handler.lastLiquidity() * handler.removeReserveABefore()) / handler.totalLiquidityBefore();    
            uint256 expectedB = (handler.lastLiquidity() * handler.removeReserveBBefore()) / handler.totalLiquidityBefore();

            uint256 actualA = handler.amountAAfter() - handler.amountABefore();
            uint256 actualB = handler.amountBAfter() - handler.amountBBefore();

            assertEq(actualA, expectedA);
            assertEq(actualB, expectedB);

        }

    }


}