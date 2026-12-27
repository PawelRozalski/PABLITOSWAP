// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;


// import test library from Foundry
import "forge-std/Test.sol";

import "../src/PablitoSwapLP.sol";
import "../src/MockERC20.sol";


contract PablitoSwapLPHandler is Test {

    PablitoSwapLP public calc;
    
    MockERC20 public tokenA;
    MockERC20 public tokenB;

    address public Degen1 = address(0x1);
    address public Degen2 = address(0x2);
    address public Degen3 = address(0x3);
    address public Degen4 = address(0x4);

    uint256 public lastSwapKBefore;             // save before swap
    uint256 public lastSwapKAfter;              // save after swap
    bool public hasExecutedSwap;                // true or false for: whether handler make one swap?

    uint256 public totalLiquidityBefore;
    uint256 public totalLiquidityAfter;

    uint256 public reserveABefore;
    uint256 public reserveBBefore;
    uint256 public reserveAAfter;
    uint256 public reserveBAfter;

    uint256 public userLiquidity;
    uint256 public lastLiquidity;

    uint256 public removeReserveABefore;
    uint256 public removeReserveBBefore;
    uint256 public removeReserveAAfter;
    uint256 public removeReserveBAfter;
    bool public hasExecutedRemoveLiquidity;
    uint256 public amountABefore;
    uint256 public amountBBefore;
    uint256 public amountAAfter;
    uint256 public amountBAfter;



    constructor (PablitoSwapLP _calc, MockERC20 _tokenA, MockERC20 _tokenB) {

        calc = _calc;

        tokenA = _tokenA;
        tokenB = _tokenB;

    }


    function addLiquidity (uint256 amountA, uint256 amountB, uint256 actorSeed) public { address[4] memory actors = [Degen1, Degen2, Degen3, Degen4];

        address actor = actors[bound(actorSeed, 0, 3)];

        // save
        uint256 reserveA = calc.reserveA();
        uint256 reserveB = calc.reserveB();

        amountA = bound(amountA, 1e18, 1000000e18);

        if (calc.totalLiquidity() > 0) {
            amountB = (amountA * reserveB + reserveA - 1) / reserveA;
        } else {
            amountB = bound(amountB, 1e6, 1000000e6);
        
        }

        tokenA.mint(actor, amountA);
        tokenB.mint(actor, amountB);

        vm.startPrank(actor);

        // approve the pool > to spend the actor tokens
        tokenA.approve(address(calc), amountA);
        tokenB.approve(address(calc), amountB);

        calc.addLiquidity(amountA, amountB);

        vm.stopPrank();

    }


    function swap (address tokenIn, uint256 amountIn, uint256 amountA, uint256 amountB, uint256 actorSeed) public { address[4] memory actors = [Degen1, Degen2, Degen3, Degen4];

        address actor = actors[bound(actorSeed, 0, 3)];

        MockERC20 tokenOut;
        uint256 reserveA;
        uint256 reserveB;
        uint256 reserveIn;
        uint256 reserveOut;


        if (tokenIn != address(tokenA) && tokenIn != address(tokenB)) return;


        amountA = bound(amountA, 1e18, 1000000e18);
        amountB = bound(amountB, 1e6, 1000000e6);

        reserveA = calc.reserveA();
        reserveB = calc.reserveB();

        if (reserveA == 0 || reserveB == 0) return;

        tokenA.mint(actor, amountA);
        tokenB.mint(actor, amountB);



        // direction swap
        if (tokenIn == address(tokenA)) {
            tokenOut = tokenB;
            amountIn = bound(amountIn, 1e18, 1000000e18);
            reserveIn = reserveA;
            reserveOut = reserveB;
        } else {
            tokenOut = tokenA;
            amountIn = bound(amountIn, 1e6, 1000000e6);
            reserveIn = reserveB;
            reserveOut = reserveA;
        }

        if (tokenIn == address(tokenA)) {
            tokenA.mint(actor, amountIn);
        } else {
            tokenB.mint(actor, amountIn);
        }

        uint256 amountWithoutFee = amountIn * (1000 - 3) / 1000;
        uint256 amountOut = (amountWithoutFee * reserveOut) / (reserveIn + amountWithoutFee);


        if (amountOut == 0) return;

        reserveABefore = calc.reserveA();
        reserveBBefore = calc.reserveB();

        lastSwapKBefore = calc.reserveA() * calc.reserveB();

        vm.startPrank(actor);

        IERC20(tokenIn).approve(address(calc), amountIn);

        calc.swap(tokenIn, amountIn, amountOut);

        vm.stopPrank();

        lastSwapKAfter = calc.reserveA() * calc.reserveB();

        // choose "true" for assert in "invariant_swapDoesNotDecreaseK"
        hasExecutedSwap = true;

        reserveAAfter = calc.reserveA();
        reserveBAfter = calc.reserveB();

    }


    function removeLiquidity (uint256 liquidity, uint256 actorSeed) public { address[4] memory actors = [Degen1, Degen2, Degen3, Degen4];

        address actor = actors[bound(actorSeed, 0, 3)];

        uint256 userLP = calc.userLiquidity(actor);

        if (userLP == 0) return;


        liquidity = bound(liquidity, 1, userLP);
        
        userLiquidity = userLP;

        lastLiquidity = liquidity;


        amountABefore = tokenA.balanceOf(actor);
        amountBBefore = tokenB.balanceOf(actor);

        removeReserveABefore = calc.reserveA();
        removeReserveBBefore = calc.reserveB();

        totalLiquidityBefore = calc.totalLiquidity(); 

        vm.startPrank(actor);

        calc.removeLiquidity(liquidity);

        vm.stopPrank();

        hasExecutedRemoveLiquidity = true;

        totalLiquidityAfter = calc.totalLiquidity();

        removeReserveAAfter = calc.reserveA();
        removeReserveBAfter = calc.reserveB();

        amountAAfter = tokenA.balanceOf(actor);
        amountBAfter = tokenB.balanceOf(actor);

    }


}