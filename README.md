
AbleDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain that automates disability grant distribution. The system provides transparent, efficient, and fair disbursement of aid to eligible recipients while maintaining accountability and preventing fraud.

## Features

### Grant Management
- **Application System**: Recipients can submit grant applications with documentation
- **Multi-tier Grant Types**: Support for various grant categories (medical, education, employment, housing, etc.)
- **Recurring Grants**: Automatic periodic disbursements for eligible recipients
- **Emergency Grants**: Fast-track processing for urgent needs

### Governance
- **Proposal System**: DAO members can propose policy changes and funding adjustments
- **Voting Mechanism**: Weighted voting based on member stakes
- **Multi-signature Approvals**: Critical operations require multiple administrator approvals
- **Transparency**: All transactions and decisions recorded on-chain

### Administration
- **Role-based Access Control**: Admins, reviewers, and recipients with different permissions
- **Application Review**: Structured workflow for grant application evaluation
- **Fund Management**: Treasury tracking and budget allocation
- **Disbursement Scheduling**: Automated and manual payment options

### Security & Compliance
- **Fraud Prevention**: Application verification and duplicate detection
- **Audit Trail**: Complete history of all grants and decisions
- **Spending Limits**: Per-recipient and per-category caps
- **Cooldown Periods**: Prevent abuse through time-gated applications

## Contract Functions

### Public Functions
- `apply-for-grant`: Submit a new grant application
- `vote-on-proposal`: Cast votes on governance proposals
- `claim-grant`: Claim approved grant funds
- `update-application-status`: Update verification status

### Read-only Functions
- `get-grant-application`: Retrieve application details
- `get-recipient-info`: Get recipient profile and history
- `get-treasury-balance`: Check available funds
- `get-proposal-status`: View proposal voting results

### Admin Functions
- `add-administrator`: Assign new admin roles
- `approve-application`: Process grant applications
- `fund-treasury`: Add funds to the grant pool
- `create-proposal`: Initiate governance proposals
- `disburse-grant`: Release approved funds

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Contract Size**: 200+ lines
- **Data Storage**: On-chain maps and variables

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing)
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone or navigate to project
cd able-dao

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy
```

## Usage Examples

### Applying for a Grant
Recipients submit applications with required documentation and grant type specification.

### Voting on Proposals
DAO members participate in governance by voting on proposed changes to grant parameters, funding allocation, or policy updates.

### Grant Disbursement
Approved grants are automatically disbursed according to the schedule (one-time or recurring).

## Security Considerations

- All grant applications require verification before approval
- Multi-signature requirements for large disbursements
- Time-locked withdrawals prevent rapid fund depletion
- Maximum grant amounts enforced per category
- Comprehensive audit logging

## Project Structure

```
able-dao/
├── contracts/
│   └── able-dao.clar
├── tests/
│   └── able-dao.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

This is a demonstration project showcasing blockchain-based grant distribution. Contributions and improvements are welcome.

## License

MIT License

## Contact

For questions or support regarding AbleDAO implementation, please refer to the documentation or open an issue.
