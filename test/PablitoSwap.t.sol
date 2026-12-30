// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;


// import test library from Foundry
import "forge-std/Test.sol";

import "../src/PablitoSwap.sol";
import "../src/MockERC20.sol";


contract PablitoSwapTest is Test {

    // contract like a variable for calculate 
    PablitoSwap public caller;
    PablitoSwapLP public calc;

        uint256 amountA = 1e18;                         // ETH
        uint256 amountB = 1500e6;                       // USDC

        MockERC20 public tokenA;        // fake token A
        MockERC20 public tokenB;        // fake token B


    // SETUP: deploy  
    function setUp() public {

        tokenA = new MockERC20();       // create fake token A
        tokenB = new MockERC20();       // create fake token B

        calc = new PablitoSwapLP(address(tokenA), address(tokenB));                                     // add data from constructor for tests

        caller = new PablitoSwap(address(tokenA), address(tokenB), address(calc));                      // add data from constructor for tests

    }


    function test_Constructor() public {

        assertEq(caller.tokenA(), address(tokenA));
        assertEq(caller.tokenB(), address(tokenB));

        address actualPablitoSwap;
        address expectedPablitoSwap;

        actualPablitoSwap = caller.owner();
        expectedPablitoSwap = address(this);

        assertEq(actualPablitoSwap, expectedPablitoSwap);

        address actualPablitoSwapLP;
        address expectedPablitoSwapLP;

        actualPablitoSwapLP = address(caller.lpContract());
        expectedPablitoSwapLP = address(calc);

        assertEq(actualPablitoSwapLP, expectedPablitoSwapLP);

    }


    function test_Constructor_RevertWhenAddressTokenAIsZero() public {

        vm.expectRevert("Invalid tokenA");
        new PablitoSwap(address(0), address(tokenB), address(lpContract));
    
    }


    function test_Constructor_RevertWhenAddressTokenBIsZero() public {

        vm.expectRevert("Invalid tokenB");
        new PablitoSwap(address(tokenA), address(0), address(lpContract));
    
    }


    function test_Constructor_RevertWhenTokensAreSame() public {

        vm.expectRevert("Tokens must be different");
        new PablitoSwap(address(tokenA), address(tokenA), address(lpContract));

    }


    function test_Constructor_RevertWhenAddressLPInvalid() public {

        vm.expectRevert("Invalid LP");
        new PablitoSwap(address(tokenA), address(tokenB), address(0));

    }


    function test_Integration_AddLiquidity() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), amountA);
        deal(address(tokenB), address(caller), amountB);

        IERC20(tokenA).approve(address(calc), amountA);
        IERC20(tokenB).approve(address(calc), amountB);

        caller.addLiquidityToLP(1e18, 1500e6);

        vm.stopPrank();
        
        assertEq(calc.reserveA(), 1e18);
        assertEq(calc.reserveB(), 1500e6);

    }


    function test_Integration_RemoveLiquidity() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), amountA);
        deal(address(tokenB), address(caller), amountB);

        IERC20(tokenA).approve(address(calc), amountA);
        IERC20(tokenB).approve(address(calc), amountB);

        caller.addLiquidityToLP(1e18, 1500e6);

        // calc (LP) read userLiquidity state for caller (main)
        uint256 amountLiquidity = calc.userLiquidity(address(caller));
        // result: 38729833462074

        vm.stopPrank();

        assertEq(amountLiquidity, 38729833462074);

        assertEq(amountA, 1e18);
        assertEq(amountB, 1500e6);

    }


    function test_Integration_RemovePieceLiquidity() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), amountA);
        deal(address(tokenB), address(caller), amountB);

        IERC20(tokenA).approve(address(calc), amountA);
        IERC20(tokenB).approve(address(calc), amountB);

        caller.addLiquidityToLP(10e17, 1500e6);

        // calc (LP) read userLiquidity state for caller (main)
        uint256 amountLiquidity = calc.userLiquidity(address(caller));
        // result: 38729833462074

        vm.stopPrank();

        uint256 pieceLiquidity = amountLiquidity / 2;

        caller.removeLiquidityFromLP(pieceLiquidity);

        assertEq(calc.userLiquidity(address(caller)), pieceLiquidity);

    }


    function test_Integration_CalculateAmountOutAB() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), 6e18);
        deal(address(tokenB), address(caller), 9000e6);

        IERC20(tokenA).approve(address(calc), 6e18);
        IERC20(tokenB).approve(address(calc), 9000e6);

        caller.addLiquidityToLP(6e18, 9000e6);

        vm.stopPrank();

        uint256 callerResultB = caller.calculateAmountInLP(2e18, address(tokenA));

        // amountWithoutFee = 2 * 997 / 1000 = 1.994 ETH
        // amountOut = (1.994 * 9000) / (6 + 1.994) = 2244.933700 USDC
        assertEq(callerResultB, 2244933700);

    }


    function test_Integration_CalculateAmountOutBA() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), 6e18);
        deal(address(tokenB), address(caller), 9000e6);

        IERC20(tokenA).approve(address(calc), 6e18);
        IERC20(tokenB).approve(address(calc), 9000e6);

        caller.addLiquidityToLP(6e18, 9000e6);

        vm.stopPrank();

        uint256 callerResultA = caller.calculateAmountInLP(3000e6, address(tokenB));

        // amountWithoutFee = 3000 * 997 / 1000 = 2991 USDC
        // amountOut = (2991 * 6) / (9000 + 2991) = 1.4969... ETH
        assertEq(callerResultA, 1496622466850137603);

    }


    function test_Integration_SwapAB() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), 6e18);
        deal(address(tokenB), address(caller), 9000000000);

        IERC20(tokenA).approve(address(calc), 6e18);
        IERC20(tokenB).approve(address(calc), 9000000000);

        caller.addLiquidityToLP(6e18, 9000000000);

        vm.stopPrank();

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), 2e18);

        IERC20(tokenA).approve(address(calc), 2e18);
    
        caller.swapInLP(address(tokenA), 2e18, 2244933700);

        uint256 reserveA = calc.reserveA();
        uint256 reserveB = calc.reserveB();

        // amountWithoutFee = 2 * 997 / 1000 = 1.994 ETH
        // amountOut = (1.994 * 9000) / (6 + 1.994) = 2244.933700 USDC
        assertEq(reserveA, 8e18);
        assertEq(reserveB, 6755066300);

    }    


    function test_Integration_SwapBA() public {

        vm.startPrank(address(caller));

        deal(address(tokenA), address(caller), 6e18);
        deal(address(tokenB), address(caller), 9000e6);

        IERC20(tokenA).approve(address(calc), 6e18);
        IERC20(tokenB).approve(address(calc), 9000e6);

        caller.addLiquidityToLP(6e18, 9000e6);

        vm.stopPrank();

        vm.startPrank(address(caller));

        deal(address(tokenB), address(caller), 3000e6);

        IERC20(tokenB).approve(address(calc), 3000e6);
    
        caller.swapInLP(address(tokenB), 3000e6, 1496622466850137603);

        uint256 reserveA = calc.reserveA();
        uint256 reserveB = calc.reserveB();

        // amountWithoutFee = 3000 * 997 / 1000 = 2991 USDC
        // amountOut = (2991 * 6) / (9000 + 2991) = 1.4969... ETH
        assertEq(reserveA, 4503377533149862397);
        assertEq(reserveB, 12000e6);

    }    


}