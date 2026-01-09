A blockchain-based pest control coordination system that rewards community-driven pest management efforts.

## Overview

PestNet is a decentralized platform that coordinates pest control activities across different locations and rewards participants for their contributions to pest management. The system creates a transparent, incentivized network where property owners, pest control professionals, and community members can collaborate to address pest issues effectively.

## Features

### Core Functionality
- **Pest Reporting**: Community members can report pest sightings and infestations
- **Control Mission Creation**: Property owners can create pest control missions with bounties
- **Service Provider Registration**: Pest control professionals can register and bid on missions
- **Community Rewards**: Token rewards for verified pest control activities
- **Reputation System**: Track and reward consistent contributors
- **Mission Tracking**: Complete lifecycle management of pest control activities

### Smart Contract Features
- **Mission Management**: Create, bid on, and complete pest control missions
- **Token Rewards**: STX-based reward system for successful pest control
- **Reputation Tracking**: Build credibility through successful completions
- **Quality Assurance**: Verification system for completed work
- **Transparent Pricing**: Open bidding system for pest control services

## How It Works

1. **Report Pest Issues**: Community members report pest problems in their area
2. **Create Missions**: Property owners create missions with specific requirements and rewards
3. **Service Bidding**: Registered pest control providers bid on available missions
4. **Mission Execution**: Selected providers complete pest control work
5. **Verification**: Work is verified through photo evidence and community validation
6. **Reward Distribution**: Tokens are distributed to successful participants

## Contract Architecture

### Main Contract: `pest-control.clar`
- Mission creation and management
- Service provider registration
- Reward distribution system
- Reputation and verification mechanisms

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone [repository-url]
cd PestNet

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local development environment
clarinet integrate
```

### Usage

1. **Register as Service Provider**: Call `register-service-provider` with your details
2. **Create Mission**: Property owners use `create-mission` to post pest control jobs
3. **Place Bid**: Service providers bid using `place-bid` function
4. **Accept Bid**: Mission creators accept bids with `accept-bid`
5. **Complete Mission**: Mark missions complete with `complete-mission`
6. **Verify Work**: Validate completion using `verify-mission`

## Contract Functions

### Public Functions
- `register-service-provider`: Register as a pest control provider
- `create-mission`: Create a new pest control mission
- `place-bid`: Bid on an available mission
- `accept-bid`: Accept a bid for your mission
- `complete-mission`: Mark a mission as completed
- `verify-mission`: Verify completed work
- `withdraw-rewards`: Withdraw earned tokens

### Read-Only Functions
- `get-mission-info`: Retrieve mission details
- `get-provider-info`: Get service provider information
- `get-user-reputation`: Check user reputation score
- `get-mission-count`: Get total number of missions
- `get-active-missions`: List all active missions

## Token Economics

- **Mission Rewards**: Tokens distributed for successful pest control
- **Reputation Bonuses**: Additional rewards for high-reputation providers
- **Community Incentives**: Rewards for accurate pest reporting
- **Quality Assurance**: Penalties for unverified or poor work

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass with `clarinet test`
6. Submit a pull request

## Security Considerations

- All transactions are verified on the Stacks blockchain
- Multi-signature verification for high-value missions
- Reputation system prevents spam and fraud
- Time-locked rewards ensure service completion

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support:
- Create an issue in the GitHub repository
- Join our Discord community
- Check the documentation wiki

## Roadmap

- [ ] Mobile app integration
- [ ] IoT sensor integration for automated pest detection
- [ ] Multi-city expansion
- [ ] Integration with existing pest control services
- [ ] Advanced analytics and reporting

---

**PestNet**: Building a cleaner, pest-free world through blockchain coordination. 🌍🐛