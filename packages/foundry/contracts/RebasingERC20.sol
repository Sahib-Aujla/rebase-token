// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {console2} from "../lib/forge-std/src/console2.sol";

// Good luck!

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract RebasingERC20 is ERC20("Rebasing Token", "RBT") {
    error RebasingERC20__InsufficientAllowance(address, address, uint256);
    error RebasingERC20__NotTheOwner();

    event Rebase(uint256 totalSupply);

    address private s_owner;
    uint256 constant DECIMAL_PRECISION = 1e18;
    uint256 immutable i_initialTotalShares;
    uint256 s_totalSupply;
    uint256 private s_sharesPerRBT;
    mapping(address => uint256) s_shares;
    mapping(address => mapping(address => uint256)) s_allowances;

    constructor(uint256 initialSupply) {
        i_initialTotalShares = initialSupply;
        s_totalSupply = initialSupply;
        s_shares[msg.sender] = initialSupply;
        s_sharesPerRBT = (initialSupply * DECIMAL_PRECISION) / initialSupply;
        s_owner = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != s_owner) {
            revert RebasingERC20__NotTheOwner();
        }
        _;
    }

    function rebase(int256 supplyDelta) external onlyOwner {
        if (supplyDelta < 0) {
            s_totalSupply -= uint256(-supplyDelta);
        } else {
            s_totalSupply += uint256(supplyDelta);
        }
        s_sharesPerRBT =
            (s_totalSupply * DECIMAL_PRECISION) /
            i_initialTotalShares;
    }

    function totalSupply() public view override returns (uint256) {
        return s_totalSupply;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return (s_shares[account] * s_sharesPerRBT) / DECIMAL_PRECISION;
    }

    function allowance(
        address owner,
        address spender
    ) public view override returns (uint256) {
        return s_allowances[owner][spender];
    }

    function approve(
        address spender,
        uint256 amount
    ) public override returns (bool) {
        s_allowances[msg.sender][spender] = amount;
        return true;
    }

    function transfer(
        address recipient,
        uint256 amount
    ) public override returns (bool) {
        uint256 shares = _rbtShares(amount);
        s_shares[recipient] += shares;
        s_shares[msg.sender] -= shares;
        return true;
    }

    function transferFrom(
        address sender,
        address recipient,
        uint256 amount
    ) public override returns (bool) {
        if (s_allowances[sender][recipient] < amount) {
            revert RebasingERC20__InsufficientAllowance(
                sender,
                recipient,
                amount
            );
        }

        uint256 shares = _rbtShares(amount);
        s_allowances[sender][recipient] -= amount;
        s_shares[recipient] += shares;
        s_shares[sender] -= shares;
        return true;
    }

    function _rbtShares(uint256 rbt) private view returns (uint256) {
        return (rbt * DECIMAL_PRECISION) / s_sharesPerRBT;
    }
}
