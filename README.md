# 🦄 Uniswap V2 Deep Dive — Foundry Learning Project

> A hands-on exploration of the Uniswap V2 core mechanics, router logic, and library internals — built and tested entirely using **Foundry**.

---

## 📚 Overview
This project documents my personal journey of **learning Uniswap V2 from the ground up**. Instead of just reading the whitepaper or docs, I decided to dive straight into the **codebase**, understand every contract, and write my own **unit tests** to validate the protocol logic.

The focus is on understanding how Uniswap V2 works at a contract level — from liquidity provisioning and swapping to the math behind `getAmountOut`, `getAmountIn`, and pair initialization.

---

## 🧩 Project Setup

### 1️⃣ Clone the Repositories
I started by exploring Uniswap’s official repositories:
```bash
git clone https://github.com/Uniswap/v2-core.git
git clone https://github.com/Uniswap/v2-periphery.git
git clone https://github.com/Uniswap/uniswap-lib.git
```

### 2️⃣ Integrate with Foundry
Then I initialized a new **Foundry** project and linked the above modules as dependencies:
```bash
forge init uniswap-learning
cd uniswap-learning
forge install Uniswap/v2-core
forge install Uniswap/v2-periphery
forge install Uniswap/uniswap-lib
```

### 3️⃣ Build
```bash
forge build
```

---

## 🧪 Testing Uniswap Internals

The real learning came from **writing tests for each component** — including the Factory, Pair, Router, and Library functions.

I implemented around **74 tests** covering:
- Pair creation and initialization
- Liquidity adding/removing (with ETH and ERC20)
- Swap logic and amount calculations
- Edge cases, reverts, and rounding behavior
- Realistic flow through `UniswapV2Router02`

Example test snippet:
```javascript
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
```

---

## ⚙️ Tech Stack

| Tool | Purpose |
|------|----------|
| **Foundry (Forge)** | Testing & scripting framework |
| **Solidity 0.8.x** | Smart contract language |
| **Uniswap V2 Core / Periphery / Lib** | Study targets |
| **Hardhat (optional)** | Cross-validation for contract behavior |

---

## 📈 Highlights

- ✅ 74 tests across Uniswap V2 core modules
- 🔍 Complete router coverage, including `addLiquidity`, `swapExactTokensForTokens`, etc.
- 🧠 Deep understanding of pair math, reserve sync, and constant product formula
- 💡 Built intuition for gas efficiency and revert behavior

---

## 🧭 Learnings
- The **constant product formula (x * y = k)** is simple but extremely powerful.
- The **Router** abstracts a lot of complexity — testing it clarifies liquidity and swap flows.
- Writing tests is the best way to learn decentralized protocols.

---

## 🧰 Commands Summary

```bash
# Build project
forge build

# Run all tests
forge test -vvv

# Test a specific file
forge test --match-path test/UniswapV2Router02.t.sol
```

---

## 🧠 Next Steps
- Simulate multi-hop swaps
- Compare Uniswap V2 and V3 mechanics
- Explore liquidity migration from V2 → V3

---

## 📜 License
This repository is for **educational purposes only**. Uniswap contracts are open-source under the **GPL-3.0 License**.

---

**Made with ⚡ Foundry and a lot of curiosity.**

