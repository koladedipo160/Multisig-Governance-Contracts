# 🏛️ Multisig Governance Contracts

A secure multisignature wallet smart contract built on Stacks blockchain, designed for DAO governance and collaborative asset management. This contract enables multiple parties to collectively control and manage digital assets with configurable approval thresholds.

## ✨ Features

- 🔐 **Multi-signature Security**: Requires multiple confirmations before executing transactions
- 👥 **Owner Management**: Add/remove wallet owners dynamically
- ⚙️ **Configurable Threshold**: Adjust required confirmations for transactions
- 💰 **STX Management**: Deposit, store, and transfer STX tokens securely
- 📊 **Transaction Tracking**: Complete audit trail of all transactions
- 🔍 **Read-only Functions**: Query wallet state and transaction details

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone this repository
2. Navigate to the project directory
3. Deploy using Clarinet:

```bash
clarinet deploy
```

## 📖 Usage

### Initialize the Wallet

```clarity
(contract-call? .multisig-governance initialize 
  (list 'SP1... 'SP2... 'SP3...) ;; owner addresses
  u2) ;; required confirmations
```

### Deposit STX

```clarity
(contract-call? .multisig-governance deposit u1000000) ;; 1 STX in microSTX
```

### Submit a Transaction

```clarity
(contract-call? .multisig-governance submit-transaction 
  'SP1ABC... ;; recipient
  u500000)   ;; amount in microSTX
```

### Confirm a Transaction

```clarity
(contract-call? .multisig-governance confirm-transaction u0) ;; transaction ID
```

### Execute a Transaction

```clarity
(contract-call? .multisig-governance execute-transaction u0) ;; transaction ID
```

## 🔧 Core Functions

### Public Functions

| Function | Description |
|----------|-------------|
| `initialize` | Set up initial owners and confirmation threshold |
| `add-owner` | Add a new wallet owner |
| `remove-owner` | Remove an existing owner |
| `change-threshold` | Modify required confirmations |
| `submit-transaction` | Propose a new transaction |
| `confirm-transaction` | Approve a pending transaction |
| `revoke-confirmation` | Remove your confirmation |
| `execute-transaction` | Execute a fully confirmed transaction |
| `deposit` | Add STX to the wallet |

### Read-only Functions

| Function | Description |
|----------|-------------|
| `get-owners` | List all wallet owners |
| `get-required-confirmations` | Current confirmation threshold |
| `get-transaction-count` | Total number of transactions |
| `get-transaction` | Get transaction details by ID |
| `is-confirmed` | Check if owner confirmed transaction |
| `get-balance` | Current wallet STX balance |
| `is-transaction-executable` | Check if transaction can be executed |

## 🛡️ Security Features

- ✅ Owner-only access controls
- ✅ Duplicate confirmation prevention
- ✅ Transaction execution safeguards
- ✅ Balance validation before transfers
- ✅ Threshold validation for governance changes

## 🏗️ Architecture

The contract uses several key data structures:

- **Owners List**: Maintains up to 10 wallet owners
- **Transactions Map**: Stores all transaction details
- **Confirmations Map**: Tracks owner approvals per transaction
- **Owner Status Map**: Quick owner validation lookup

## 🧪 Testing

Run the test suite with Clarinet:

```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

Built with ❤️ for the Stacks ecosystem
```

## Git Commit Message

```
feat: implement multisig governance contract with DAO asset management
```

## GitHub Pull Request Title

```
🏛️ Add Multisig Governance Contract for DAO Asset Management
```

## GitHub Pull Request Description

```markdown
## Summary
This PR introduces a comprehensive multisignature governance contract designed for DAO asset management on the Stacks blockchain.

## What's Added
- ✅ Complete multisig wallet implementation with configurable thresholds
- ✅ Owner management system (add/remove owners dynamically)
- ✅ Secure transaction proposal, confirmation, and execution workflow
- ✅ STX deposit and transfer capabilities
- ✅ Comprehensive read-only functions for wallet state queries
- ✅ Full documentation with usage examples

## Key Features
- 🔐 Multi-signature security requiring multiple confirmations
- 👥 Support for up to 10 wallet owners
- ⚙️ Configurable approval thresholds
- 💰 Native STX token management
- 📊 Complete transaction audit trail
- 🛡️ Robust security controls and validation

## Testing
- Contract passes all Clarinet validation checks
- Implements proper error handling and access controls
- Ready for deployment and integration

This contract provides a solid foundation for DAO governance and collaborative asset management with enterprise-grade security features.
