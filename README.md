# Weather Micro Insurance

A parametric crop insurance system built on the Stacks blockchain using Clarity smart contracts. This system provides automated insurance payouts based on weather indices (rainfall and temperature) verified by oracles, eliminating traditional claims processing delays.

## Overview

Weather Micro Insurance enables farmers and agricultural stakeholders to purchase parametric insurance policies that automatically trigger payouts when predefined weather conditions are met. The system uses blockchain-based oracles to verify weather data and executes claims instantly without manual intervention.

## System Architecture

### Smart Contracts

1. **policy-book** - Policy Management Contract
   - Creates and manages insurance policies
   - Handles premium payments and policy registration
   - Tracks coverage amounts, locations, and policy terms
   - Maintains policy holder records

2. **payout-engine** - Claims Processing Contract
   - Monitors oracle-verified weather indices
   - Automatically triggers payouts when conditions are met
   - Processes claims based on parametric triggers
   - Manages fund distribution to policy holders

## Key Features

- **Parametric Insurance**: Payouts triggered automatically by weather indices rather than loss assessment
- **Oracle Integration**: Weather data verified by decentralized oracles
- **Instant Claims**: No manual claims processing required
- **Transparent**: All policy terms and payouts recorded on-chain
- **Immutable**: Policy terms cannot be changed after creation
- **Trustless**: Smart contracts execute automatically without intermediaries

## How It Works

1. **Policy Creation**: Farmers purchase policies by specifying location, coverage amount, and premium
2. **Weather Monitoring**: Oracles continuously report weather data (rainfall/temperature)
3. **Automatic Triggers**: When indices exceed defined thresholds, payouts are triggered
4. **Instant Payout**: Funds are automatically transferred to policy holders

## Weather Index Parameters

- **Rainfall Index**: Measured in millimeters over specified periods
- **Temperature Index**: Measured in degrees Celsius (max/min thresholds)
- **Location**: GPS coordinates for precise weather data matching
- **Time Period**: Policy coverage duration and measurement windows

## Use Cases

- Drought protection for crop farmers
- Excess rainfall coverage
- Temperature extremes (frost/heat wave protection)
- Seasonal weather risk management
- Agricultural business continuity

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet unit tests

## Getting Started

### Prerequisites

- Clarinet installed
- Stacks wallet
- STX tokens for transactions

### Installation

```bash
git clone <repository-url>
cd Weather-Micro-Insurance
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Interaction

### Creating a Policy

Policies are created through the `policy-book` contract with parameters:
- Location coordinates
- Coverage amount
- Premium payment
- Policy duration
- Weather index thresholds

### Claiming Payouts

Claims are automatically processed by the `payout-engine` when:
- Oracle reports weather data exceeding thresholds
- Policy is active and valid
- Coverage amount is available

## Security Considerations

- All policy terms are immutable once created
- Oracle data is verified and time-stamped
- Fund management follows best practices
- Access controls on administrative functions

## Future Enhancements

- Multi-oracle consensus mechanisms
- Dynamic premium pricing
- Reinsurance pool integration
- Mobile app interface
- Historical weather data analytics

## License

MIT

## Contributing

Contributions are welcome! Please open issues or submit pull requests.

## Contact

For questions or support, please open an issue in the repository.
