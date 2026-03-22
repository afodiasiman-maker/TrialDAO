## Overview

TrialDAO enables transparent, decentralized governance of clinical trials through community participation. The system allows researchers to propose clinical studies, enables community members to vote on trial proposals, and provides mechanisms for ongoing oversight and milestone tracking.

## Features

### Core Functionality
- **Trial Proposal System**: Researchers can submit detailed clinical trial proposals
- **Community Voting**: Token holders vote on trial proposals and key decisions  
- **Milestone Tracking**: Monitor trial progress through predefined checkpoints
- **Participant Management**: Register and manage trial participants
- **Fund Management**: Transparent allocation and distribution of trial funding
- **Governance Token**: STX-based voting system for decision making

### Key Components
- **Proposal Creation**: Submit new clinical trial proposals with metadata
- **Voting Mechanism**: Weighted voting based on token holdings
- **Trial Lifecycle**: Track trials from proposal through completion
- **Safety Monitoring**: Community oversight of trial safety and ethics
- **Result Publishing**: Transparent publication of trial results

## Smart Contract Architecture

The TrialDAO system consists of a single comprehensive smart contract (`trial-dao.clar`) that handles:

- Trial proposal management
- Voting and governance mechanisms  
- Participant registration and tracking
- Milestone and progress monitoring
- Fund allocation and management
- Safety and oversight features

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for interactions

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Install dependencies:
   ```bash
   npm install
   ```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

## Usage

### For Researchers
1. Submit trial proposals with detailed metadata
2. Provide milestone schedules and funding requirements
3. Report progress and results transparently

### For Community Members  
1. Review trial proposals and vote on approval
2. Monitor ongoing trials and milestone completion
3. Participate in governance decisions

### For Participants
1. Register for approved clinical trials
2. Track participation status and progress
3. Access trial information and updates

## Contract Functions

### Core Functions
- `propose-trial`: Submit new clinical trial proposals
- `vote-on-proposal`: Vote on pending trial proposals
- `register-participant`: Register participants for approved trials
- `update-milestone`: Update trial milestone completion
- `distribute-funds`: Allocate funding for approved trials

### Governance Functions
- `get-trial-info`: Retrieve trial details and status
- `get-voting-power`: Check user's voting weight
- `get-proposal-status`: View proposal voting results

## Data Structures

### Trial Proposal
- Unique trial ID
- Researcher principal
- Title and description
- Target participant count
- Funding requirements
- Timeline and milestones
- Safety protocols

### Voting Record
- Proposal ID reference
- Voter principal
- Vote choice (approve/reject)
- Voting weight
- Timestamp

## Security Features

- **Access Control**: Role-based permissions for different user types
- **Voting Integrity**: Secure voting mechanisms with proper validation
- **Fund Safety**: Protected fund management with multi-signature requirements
- **Data Immutability**: Permanent record of all trial activities

## Testing

The project includes comprehensive tests covering:
- Trial proposal creation and validation
- Voting mechanisms and result calculation
- Participant registration workflows
- Milestone tracking functionality
- Error handling and edge cases

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This is experimental software for educational and research purposes. Not intended for production use without thorough security auditing. Clinical trial oversight should always comply with relevant regulatory requirements and ethical guidelines.