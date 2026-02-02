A blockchain-based platform that pairs NGO contributions with verified crisis zones, ensuring transparent and efficient aid distribution during emergencies.

## Overview

This system enables organizations to contribute funds that are automatically matched and allocated to legitimate disaster relief efforts. The platform verifies crisis zones through trusted authorities, manages donation pools, and ensures that matching funds are distributed fairly based on predefined criteria.

## Core Features

### Disaster Zone Registration
- Trusted authorities can register verified disaster zones
- Each zone includes severity level, affected population, and relief requirements
- Zones have active/inactive status based on ongoing needs

### NGO Participation
- Organizations register to participate in the matching program
- Build reputation through successful aid distribution
- Track total contributions and matching history

### Donation Pools
- Separate pools for each disaster zone
- Automatic matching of NGO donations at configurable rates
- Real-time tracking of total funds and remaining match allocation

### Matching Mechanism
- Configurable matching ratios (1:1, 2:1, etc.)
- First-come-first-served matching up to pool limits
- Transparent distribution records

### Authority Management
- Multi-signature authority system for zone verification
- Ability to add/remove trusted verifiers
- Emergency pause functionality

## Contract Functions

### Admin Functions
- `initialize-contract`: Set up contract owner and initial parameters
- `add-authority`: Grant verification rights to trusted entities
- `remove-authority`: Revoke verification rights
- `update-matching-rate`: Adjust global matching ratio
- `toggle-emergency-pause`: Freeze contract operations if needed

### Disaster Zone Management
- `register-disaster-zone`: Create new verified disaster entry
- `update-zone-status`: Mark zones as active or resolved
- `update-zone-severity`: Adjust crisis level as situation evolves

### NGO Operations
- `register-ngo`: Join the matching program
- `donate-to-zone`: Contribute funds and trigger matching
- `withdraw-matched-funds`: Claim matched donations for relief work

### Pool Management
- `fund-matching-pool`: Add funds available for matching
- `allocate-pool-to-zone`: Designate matching funds for specific disasters

### Query Functions
- `get-disaster-zone`: Retrieve zone details
- `get-ngo-info`: View organization statistics
- `get-pool-balance`: Check available matching funds
- `get-donation-record`: Verify specific contributions

## Technical Details

- Built with Clarity smart contract language
- Designed for Stacks blockchain
- Uses principal-based authentication
- Implements comprehensive error handling
- No external contract dependencies

## Data Structures

### Disaster Zones
- Unique identifier
- Geographic location
- Severity score (1-10)
- Affected population count
- Required relief amount
- Current status

### NGO Records
- Registration timestamp
- Total donated amount
- Number of zones supported
- Reputation score

### Donation Pools
- Total available for matching
- Allocated amounts per zone
- Remaining unmatched balance

## Security Features

- Authority-based zone verification
- Emergency pause mechanism
- Withdrawal limits and validation
- Duplicate registration prevention
- Balance verification before transfers

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Development

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Open interactive console
clarinet console
```

## Use Cases

1. **Natural Disasters**: Earthquakes, floods, hurricanes requiring immediate aid
2. **Humanitarian Crises**: Refugee situations needing long-term support
3. **Emergency Response**: Rapid deployment of matched funds to affected areas
4. **Transparent Giving**: Donors verify exact matching and allocation

## Matching Examples

- NGO donates 1000 STX to earthquake relief
- System matches with 1000 STX (1:1 ratio)
- Total 2000 STX available for disaster zone
- NGO withdraws combined 2000 STX for aid distribution

## Future Enhancements

- Multi-token support beyond STX
- Time-limited matching campaigns
- Graduated matching rates based on zone severity
- Integration with external verification oracles
- Automated distribution to beneficiaries

## License

MIT License - Open source for humanitarian benefit
