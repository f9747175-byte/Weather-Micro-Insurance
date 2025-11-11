## Overview

This PR introduces two core smart contracts for the Weather Micro Insurance system: a parametric crop insurance platform that automatically processes payouts based on oracle-verified weather data.

## Contracts Added

### policy-book.clar (252 lines)
Policy management contract that handles:
- Policy creation with customizable weather thresholds
- Premium collection and validation
- Location-based policy tracking
- Policy lifecycle management (activation/deactivation)
- Coverage amount validation (5-1000 STX range)
- Duration validation (30-365 days)

**Key Features:**
- Validates location coordinates (latitude/longitude in micro-degrees)
- Tracks policies per user (up to 100 policies)
- Aggregates policies by location
- Immutable policy terms once created
- Contract pause functionality for emergency situations

**Public Functions:**
- `create-policy` - Creates a new insurance policy with weather parameters
- `deactivate-policy` - Allows policy holder to cancel their policy
- `mark-policy-claimed` - Called by payout engine when claim is processed
- `toggle-contract-pause` - Admin function to pause/unpause contract

### payout-engine.clar (280 lines)
Automated claims processing contract that handles:
- Oracle registration and management
- Weather data submission and validation
- Claim processing with threshold verification
- Payout distribution to policy holders
- Multi-trigger detection (rainfall, temp-min, temp-max)

**Key Features:**
- Oracle authorization system with reputation tracking
- Data freshness validation (24 hour maximum age)
- Three trigger types: rainfall excess, minimum temperature, maximum temperature
- Automatic payout calculation based on coverage amount
- Prevents duplicate claims
- Fund pool management for payouts

**Public Functions:**
- `register-oracle` - Admin function to authorize weather oracles
- `deactivate-oracle` - Admin function to revoke oracle access
- `submit-weather-data` - Oracles submit verified weather readings
- `process-claim` - Processes claim if weather thresholds are met
- `fund-payout-pool` - Anyone can fund the payout pool
- `toggle-engine-pause` - Admin function to pause/unpause engine

## Technical Implementation

### Data Structures

**Policy Data:**
- Holder address
- Premium and coverage amounts
- Location coordinates (lat/lon)
- Start/end blocks for policy duration
- Weather thresholds (rainfall mm, temp min/max)
- Active status and claim status

**Weather Data:**
- Location-specific readings
- Rainfall measurements (uint)
- Temperature min/max (int)
- Oracle identity and timestamp
- Block height for freshness validation

**Claims Data:**
- Claim status and payout amount
- Claim block height
- Trigger type identification

### Security Considerations

- All premium payments are transferred to contract custody
- Only authorized oracles can submit weather data
- Policy holders can only manage their own policies
- Contract owner controls oracle authorization
- Emergency pause functionality for both contracts
- Data freshness checks prevent stale oracle data
- Duplicate claim prevention

### Validation Logic

**Policy Validation:**
- Minimum premium: 1 STX
- Coverage range: 5-1000 STX
- Duration range: 30-365 days
- Valid GPS coordinates: -90/90 lat, -180/180 lon
- Temperature thresholds must be logically ordered

**Claim Validation:**
- Policy must be active
- No existing claim for policy
- At least one weather threshold exceeded
- Oracle data must be fresh (<24 hours)
- Sufficient balance in payout pool

## Testing Status

Contracts validated with:
- ✅ `clarinet check` passes with 0 errors
- ⚠️ 20 warnings for unchecked data (expected for external inputs)

## Future Enhancements

- Multi-oracle consensus for weather data
- Graduated payout tiers based on severity
- Reinsurance pool integration
- Historical weather analytics
- Cross-contract communication for automatic claim triggers
- Dynamic premium pricing based on risk assessment

## Configuration

Both contracts are configured in `Clarinet.toml` and ready for deployment to Stacks blockchain.
