ZenDAO is a decentralized autonomous organization (DAO) designed to fund and manage community wellness retreats. Members can propose wellness retreat initiatives, vote on proposals, contribute funding, and participate in governance decisions that promote collective health and wellbeing.

## Features

### Core Functionality

- **Proposal System**: Members can create proposals for wellness retreat initiatives with detailed budgets and timelines
- **Voting Mechanism**: Token-weighted voting system for proposal approval
- **Treasury Management**: Secure handling of DAO funds for approved retreats
- **Membership Management**: Track member participation, contributions, and voting power
- **Retreat Funding**: Direct fund disbursement to approved wellness retreat organizers
- **Transparency**: On-chain tracking of all proposals, votes, and fund movements

### Key Components

1. **Governance Token System**: Members receive voting power based on contributions
2. **Proposal Lifecycle**: Creation → Voting → Execution → Completion
3. **Fund Management**: Deposit, withdrawal, and allocation tracking
4. **Member Registry**: Active member tracking with contribution history
5. **Voting Periods**: Time-bound voting windows for democratic decision-making

## Smart Contract Architecture

The wellness retreat DAO is implemented as a single Clarity smart contract that handles:

- Member registration and management
- Proposal creation and tracking
- Voting logic and vote counting
- Treasury operations
- Retreat funding disbursement
- Administrative functions

## How It Works

1. **Join the DAO**: Members deposit STX tokens to join and receive voting power
2. **Create Proposals**: Members propose wellness retreats with budget requirements
3. **Vote on Proposals**: Members vote to approve or reject retreat proposals
4. **Fund Retreats**: Approved proposals receive funding from the DAO treasury
5. **Complete Retreats**: Organizers mark retreats as completed after execution

## Technical Details

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet CLI
- **Testing**: Clarinet check and unit tests

## Project Structure

```
zendao/
├── contracts/
│   └── wellness-retreat-dao.clar
├── tests/
│   └── wellness-retreat-dao.test.ts
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
cd zendao

# Check contract syntax
clarinet check

# Run tests
npm install
npm test
```

## Usage

### For Members

1. Deposit STX to join the DAO
2. Browse active proposals
3. Vote on retreat initiatives
4. Track your voting power and contributions

### For Organizers

1. Submit wellness retreat proposals
2. Provide detailed budgets and timelines
3. Receive funding upon approval
4. Complete and report on retreat outcomes

## Governance

- **Voting Period**: 1440 blocks (~10 days)
- **Quorum**: Minimum participation required for valid votes
- **Approval Threshold**: Majority votes needed to pass proposals
- **Proposal Bond**: Small deposit required to create proposals (prevents spam)

## Security Considerations

- All funds are held securely in the contract
- Proposal execution requires successful vote completion
- Only approved withdrawals are permitted
- Administrative functions are owner-restricted
- Member verification prevents duplicate registrations

## Contributing

This project welcomes contributions for:
- Feature enhancements
- Security improvements
- Documentation updates
- Test coverage expansion

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

---

**Built with Clarity on Stacks**
