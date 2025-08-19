# SafeGuard

SafeGuard is a DeFi lending smart contract with comprehensive insurance backing for all lending operations. Built on the Stacks blockchain using Clarity, SafeGuard provides secure, collateralized lending with built-in insurance coverage to protect both lenders and borrowers.

## 🚀 Features

- **Collateralized Lending**: Over-collateralized loans with a 150% collateralization ratio
- **Insurance-Backed Operations**: Comprehensive insurance pool to cover loan defaults and shortfalls
- **Liquidation Protection**: Automated liquidation system when collateral falls below 120% threshold
- **Multi-User Support**: Each user can hold up to 10 active loans simultaneously
- **Interest Calculation**: Dynamic interest calculation based on loan duration (5% annual rate)
- **Emergency Controls**: Contract pause/unpause functionality for emergency situations
- **Rewards System**: Insurance providers earn rewards for contributing to the coverage pool

## 📋 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Minimum Loan**: 100 STX
- **Maximum Loan**: 100,000 STX
- **Collateral Ratio**: 150% (borrowers must provide 150% collateral value)
- **Liquidation Threshold**: 120% (loans are liquidatable when collateral drops below this)
- **Interest Rate**: 5% annually (500 basis points)
- **Insurance Premium**: 2% of loan amount

## 🛠 Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/SafeGuard.git
cd SafeGuard
```

2. Navigate to the contract directory:
```bash
cd SafeGuard_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Check contract:
```bash
clarinet check
```

## 📖 Usage Examples

### For Insurance Providers

```clarity
;; Provide 1000 STX to the insurance pool
(contract-call? .SafeGuard provide-insurance u100000000000)

;; Withdraw earned rewards
(contract-call? .SafeGuard withdraw-insurance-rewards)
```

### For Borrowers

```clarity
;; Deposit 1500 STX as collateral
(contract-call? .SafeGuard deposit-collateral u150000000000)

;; Request a 1000 STX loan for 1000 blocks (~7 days)
(contract-call? .SafeGuard request-loan u100000000000 u1000)

;; Repay the loan with interest
(contract-call? .SafeGuard repay-loan u1)
```

### For Liquidators

```clarity
;; Liquidate an undercollateralized loan
(contract-call? .SafeGuard liquidate-loan u1)
```

## 📚 Contract Functions

### Public Functions

#### `provide-insurance (amount uint)`
Allows users to contribute STX to the insurance pool and earn rewards.
- **Parameters**: `amount` - Amount of STX to contribute
- **Returns**: `(response uint uint)` - Amount contributed or error

#### `deposit-collateral (amount uint)`
Deposit STX as collateral for future loans.
- **Parameters**: `amount` - Amount of STX to deposit
- **Returns**: `(response uint uint)` - Amount deposited or error

#### `request-loan (loan-amount uint) (loan-duration-blocks uint)`
Request a collateralized loan.
- **Parameters**: 
  - `loan-amount` - Amount of STX to borrow
  - `loan-duration-blocks` - Duration of loan in blocks
- **Returns**: `(response uint uint)` - Loan ID or error

#### `repay-loan (loan-id uint)`
Repay an active loan with accrued interest.
- **Parameters**: `loan-id` - ID of the loan to repay
- **Returns**: `(response uint uint)` - Total repayment amount or error

#### `liquidate-loan (loan-id uint)`
Liquidate an undercollateralized loan.
- **Parameters**: `loan-id` - ID of the loan to liquidate
- **Returns**: `(response uint uint)` - Collateral amount claimed or error

#### `withdraw-insurance-rewards ()`
Withdraw earned rewards from providing insurance coverage.
- **Returns**: `(response uint uint)` - Amount withdrawn or error

### Read-Only Functions

#### `get-loan (loan-id uint)`
Retrieve loan details by ID.

#### `get-user-loans (user principal)`
Get list of loan IDs for a specific user.

#### `get-collateral-balance (user principal)`
Get user's available collateral balance.

#### `get-insurance-provider (provider principal)`
Get insurance provider details and rewards.

#### `get-contract-stats ()`
Get overall contract statistics.

#### `get-loan-health (loan-id uint)`
Calculate health ratio for a specific loan.

## 🚀 Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contract SafeGuard
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```
3. Review and apply:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## 🔐 Security Notes

### Risk Factors
- **Collateral Risk**: Market volatility may affect collateral values
- **Smart Contract Risk**: Code vulnerabilities could be exploited
- **Liquidation Risk**: Rapid price changes may trigger unwanted liquidations

### Security Features
- **Over-collateralization**: 150% collateral requirement provides buffer
- **Insurance Pool**: Covers shortfalls from liquidated loans
- **Emergency Pause**: Contract owner can halt operations if needed
- **Input Validation**: All functions include comprehensive input validation

### Best Practices
- Always maintain sufficient collateral above liquidation threshold
- Monitor loan health ratios regularly
- Consider market volatility when setting loan durations
- Insurance providers should assess risk before contributing

## 🧪 Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## 📊 Contract Statistics

The contract maintains several key metrics:
- Total loans issued
- Total insurance pool size
- Active loan count
- Contract pause status

Access these via the `get-contract-stats` function.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

This project is licensed under the ISC License.

## 🆘 Support

For questions or issues:
- Create an issue on GitHub
- Check existing documentation
- Review test cases for usage examples

## ⚠️ Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and risk assessments before deploying to mainnet or using with significant funds. DeFi protocols involve inherent risks including but not limited to smart contract bugs, market volatility, and liquidation risks.