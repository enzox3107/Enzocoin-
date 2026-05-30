// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EnzoCoin} from "../src/EnzoCoin.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

contract EnzoCoinTest is Test {
    EnzoCoin internal token;
    address internal deployer;
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    function setUp() public {
        // El contrato de test es msg.sender cuando hace `new EnzoCoin()`,
        // así que `address(this)` es el deployer y, por tanto, el owner inicial
        // y el holder de los 1000 ENZO iniciales.
        deployer = address(this);
        token = new EnzoCoin();
    }

    function test_Constructor_NameIsEnzoCoin() public view {
        assertEq(token.name(), "EnzoCoin");
    }

    function test_Constructor_SymbolIsENZO() public view {
        assertEq(token.symbol(), "ENZO");
    }

    function test_Constructor_Decimalsis18() public view {
        // 18 es el default de ERC20 de OpenZeppelin; no lo sobrescribimos.
        assertEq(token.decimals(), 18);
    }

    function test_Constructor_TotalSupplyIs1000Tokens() public view {
        assertEq(token.totalSupply(), 1000 * 10 ** token.decimals());
    }

    function test_Constructor_DeployerHoldsEntireSupply() public view {
        assertEq(token.balanceOf(deployer), 1000 * 10 ** token.decimals());
    }

    function test_Constructor_DeployerIsOwner() public view {
        assertEq(token.owner(), deployer);
    }

    // ---------- mint ----------

    function test_Mint_OwnerIncreasesRecipientBalance() public {
        uint256 amount = 500 * 10 ** token.decimals();
        token.mint(alice, amount);
        assertEq(token.balanceOf(alice), amount);
    }

    function test_Mint_OwnerIncreasesTotalSupply() public {
        uint256 supplyBefore = token.totalSupply();
        uint256 amount = 500 * 10 ** token.decimals();
        token.mint(alice, amount);
        assertEq(token.totalSupply(), supplyBefore + amount);
    }

    function test_Mint_EmitsTransferEventFromZeroAddress() public {
        uint256 amount = 42 * 10 ** token.decimals();
        // Verificamos que se emite Transfer(address(0), alice, amount):
        // los 3 'true' son los topics indexed (from, to) + checkData del value;
        // el 4º 'true' obliga a que el data field coincida exactamente.
        vm.expectEmit(true, true, false, true, address(token));
        emit IERC20.Transfer(address(0), alice, amount);
        token.mint(alice, amount);
    }

    function test_Mint_RevertsWhenCalledByNonOwner() public {
        // alice no es owner. Ownable revierte con OwnableUnauthorizedAccount(alice).
        vm.expectRevert(
            abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice)
        );
        vm.prank(alice);
        token.mint(bob, 1);
    }

    function test_Mint_RevertsWhenMintingToZeroAddress() public {
        // OZ ERC20 protege _mint contra el address(0) como destinatario.
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InvalidReceiver.selector, address(0))
        );
        token.mint(address(0), 1);
    }

    function test_Mint_AllowsMintingExactlyUpToCap() public {
        uint256 room = token.MAX_SUPPLY() - token.totalSupply();
        token.mint(alice, room);
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
    }

    function test_Mint_RevertsWhenExceedingCap() public {
        uint256 room = token.MAX_SUPPLY() - token.totalSupply();
        uint256 overshoot = room + 1;
        vm.expectRevert(
            abi.encodeWithSelector(
                EnzoCoin.EnzoCoinSupplyCapExceeded.selector,
                token.MAX_SUPPLY(),
                token.totalSupply() + overshoot
            )
        );
        token.mint(alice, overshoot);
    }

    // ---------- transfer (heredado de ERC20) ----------

    function test_Transfer_MovesTokensBetweenAccounts() public {
        uint256 amount = 100 * 10 ** token.decimals();
        uint256 deployerBefore = token.balanceOf(deployer);
        token.transfer(alice, amount);
        assertEq(token.balanceOf(deployer), deployerBefore - amount);
        assertEq(token.balanceOf(alice), amount);
    }

    function test_Transfer_RevertsWhenInsufficientBalance() public {
        // alice tiene 0 ENZO y trata de enviar 1 wei de ENZO.
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientBalance.selector, alice, 0, 1)
        );
        vm.prank(alice);
        token.transfer(bob, 1);
    }

    function test_Transfer_RevertsWhenRecipientIsZeroAddress() public {
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InvalidReceiver.selector, address(0))
        );
        token.transfer(address(0), 1);
    }

    // ---------- approve (heredado de ERC20) ----------

    function test_Approve_SetsAllowance() public {
        uint256 amount = 250 * 10 ** token.decimals();
        vm.prank(alice);
        token.approve(bob, amount);
        assertEq(token.allowance(alice, bob), amount);
    }

    function test_Approve_OverwritesPreviousAllowance() public {
        // approve NO suma: sustituye. Conocido como "ERC-20 approve race":
        // cambiar X por Y deja una ventana donde el spender podría gastar X+Y.
        vm.startPrank(alice);
        token.approve(bob, 100);
        token.approve(bob, 50);
        vm.stopPrank();
        assertEq(token.allowance(alice, bob), 50);
    }

    function test_Approve_EmitsApprovalEvent() public {
        uint256 amount = 7 * 10 ** token.decimals();
        vm.expectEmit(true, true, false, true, address(token));
        emit IERC20.Approval(alice, bob, amount);
        vm.prank(alice);
        token.approve(bob, amount);
    }

    // ---------- transferFrom (heredado de ERC20) ----------

    function test_TransferFrom_SpenderMovesTokensOnBehalfOfOwner() public {
        uint256 allowanceAmount = 300 * 10 ** token.decimals();
        uint256 transferAmount = 200 * 10 ** token.decimals();

        // deployer aprueba a alice como spender.
        token.approve(alice, allowanceAmount);

        // alice mueve tokens del deployer a bob.
        vm.prank(alice);
        token.transferFrom(deployer, bob, transferAmount);

        assertEq(token.balanceOf(bob), transferAmount);
        assertEq(token.balanceOf(deployer), 1000 * 10 ** token.decimals() - transferAmount);
    }

    function test_TransferFrom_DecreasesAllowance() public {
        uint256 allowanceAmount = 300 * 10 ** token.decimals();
        uint256 transferAmount = 120 * 10 ** token.decimals();

        token.approve(alice, allowanceAmount);

        vm.prank(alice);
        token.transferFrom(deployer, bob, transferAmount);

        assertEq(token.allowance(deployer, alice), allowanceAmount - transferAmount);
    }

    function test_TransferFrom_RevertsWhenInsufficientAllowance() public {
        // deployer no aprobó nada a alice; allowance(deployer, alice) == 0.
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, alice, 0, 1)
        );
        vm.prank(alice);
        token.transferFrom(deployer, bob, 1);
    }
}
