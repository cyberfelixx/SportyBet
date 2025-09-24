# SportyBet Smart Contract

A comprehensive synthetic prediction market smart contract for sports outcomes and performance metrics, built on the Stacks blockchain using Clarity.

## Overview

SportyBet enables users to create and participate in prediction markets for sports events. The contract implements a dynamic odds system where probabilities adjust based on betting activity, creating a decentralized sports betting platform.

## Features

### Core Functionality
- **Market Creation**: Users can create prediction markets for sports events with 2-5 outcomes
- **Dynamic Odds**: Probabilities automatically adjust based on betting volume
- **Oracle Resolution**: Trusted oracles resolve markets after events conclude
- **Payout Distribution**: Winners receive proportional shares of the total pool
- **Performance Tracking**: Detailed statistics for market analysis

### Key Components
- **Synthetic Markets**: No actual sports data required - outcomes determined by oracles
- **STX Integration**: Native Stacks token for all betting transactions
- **Fee Structure**: 2.5% oracle fee to incentivize reliable market resolution
- **Security**: Comprehensive input validation and error handling

## Contract Structure

### Data Maps

#### Markets
Stores core market information:
```clarity
{
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    creator: principal,
    end-time: uint,
    resolution-time: uint,
    total-pool: uint,
    outcome-count: uint,
    is-resolved: bool,
    winning-outcome: (optional uint),
    oracle: principal
}
```

#### Market Outcomes
Tracks individual betting options:
```clarity
{
    description: (string-ascii 200),
    total-staked: uint,
    probability: uint
}
```

#### User Positions
Records user bets and shares:
```clarity
{
    amount-staked: uint,
    shares: uint,
    claimed: bool
}
```

## Usage Guide

### 1. Initialize Contract
Only the contract owner can initialize:
```clarity
(contract-call? .sportybet initialize)
```

### 2. Add Oracle
Authorize trusted oracles:
```clarity
(contract-call? .sportybet add-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 3. Create Market
Create a new prediction market:
```clarity
(contract-call? .sportybet create-market
    "Premier League: Arsenal vs Chelsea"
    "Match outcome prediction for Arsenal vs Chelsea"
    "football"
    u1000000  ;; end-time (block height)
    u1001000  ;; resolution-time (block height)
    "Arsenal Wins"
    "Chelsea Wins"
    (some "Draw")
    none
    none
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; oracle
)
```

### 4. Place Bet
Bet on market outcomes:
```clarity
(contract-call? .sportybet place-bet
    u1        ;; market-id
    u0        ;; outcome-id (0 = Arsenal Wins)
    u1000000  ;; amount in microSTX
)
```

### 5. Resolve Market
Oracle resolves the market:
```clarity
(contract-call? .sportybet resolve-market
    u1  ;; market-id
    u0  ;; winning-outcome-id
)
```

### 6. Claim Winnings
Winners claim their payouts:
```clarity
(contract-call? .sportybet claim-winnings
    u1  ;; market-id
    u0  ;; outcome-id
)
```

## Economic Model

### Dynamic Probability Calculation
Probabilities are calculated based on the proportion of total stakes:
```
probability = (outcome_stakes / total_market_pool) * 10000
```

### Share Calculation
User shares are calculated inversely to probability:
```
shares = (stake_amount * 10000) / current_probability
```

### Payout Distribution
- **Winners**: Share the pool proportionally based on their shares
- **Oracle Fee**: 2.5% of total pool goes to the resolving oracle
- **Losers**: Lose their staked amount

## Market Lifecycle

1. **Creation**: Market created with outcomes and timing parameters
2. **Betting Period**: Users place bets, odds adjust dynamically
3. **Event Occurs**: Real-world sports event takes place
4. **Resolution Window**: Oracle resolves market after resolution-time
5. **Claim Period**: Winners claim their proportional payouts

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Market or data not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-invalid-amount | Invalid bet amount |
| u104 | err-market-closed | Market betting period has ended |
| u105 | err-market-not-resolved | Market hasn't been resolved yet |
| u106 | err-already-resolved | Market already resolved |
| u107 | err-insufficient-balance | Insufficient STX balance |
| u108 | err-invalid-outcome | Invalid outcome ID |
| u109 | err-already-claimed | Winnings already claimed |
| u110-115 | Various validation errors | Market creation and timing validation |

## Read-Only Functions

### Market Information
```clarity
;; Get market details
(get-market u1)

;; Get specific outcome
(get-market-outcome u1 u0)

;; Get user position
(get-user-position 'ST1... u1 u0)

;; Get market statistics
(get-market-stats u1)

;; Get latest market ID
(get-market-counter)
```

## Security Considerations

### Input Validation
- All user inputs are validated before processing
- Market timing constraints enforced
- Outcome bounds checking

### Oracle Security
- Only authorized oracles can resolve markets
- Oracle authorization managed by contract owner
- Resolution timing enforced

### Economic Security
- STX transfers handled securely
- Proper accounting of stakes and payouts
- Prevention of double-claiming

## Deployment

### Prerequisites
- Stacks blockchain testnet/mainnet access
- Clarity CLI tools
- STX tokens for deployment

### Deploy Steps
1. Compile the contract: `clarinet check`
2. Deploy to testnet: `clarinet deploy --testnet`
3. Initialize the contract
4. Add authorized oracles
5. Ready for market creation!

## Example Markets

### Football Match
```clarity
Market: "Champions League Final: Real Madrid vs Manchester City"
Outcomes: ["Real Madrid Wins", "Manchester City Wins", "Draw"]
Category: "football"
```

### Basketball Game
```clarity
Market: "NBA Finals Game 7: Lakers vs Celtics"
Outcomes: ["Lakers Win", "Celtics Win", "Over 220 Points", "Under 220 Points"]
Category: "basketball"
```

### Performance Metrics
```clarity
Market: "Cristiano Ronaldo Goals in World Cup"
Outcomes: ["0-2 Goals", "3-5 Goals", "6+ Goals"]
Category: "performance"
```

## Integration Guide

### Frontend Integration
```javascript
// Connect to Stacks
import { StacksMainnet, StacksTestnet } from '@stacks/network';
import { callReadOnlyFunction, makeContractCall } from '@stacks/transactions';

// Read market data
const marketData = await callReadOnlyFunction({
  network: new StacksTestnet(),
  contractAddress: 'ST1...',
  contractName: 'sportybet',
  functionName: 'get-market',
  functionArgs: [uintCV(1)]
});

// Place bet
const betTx = await makeContractCall({
  network: new StacksTestnet(),
  contractAddress: 'ST1...',
  contractName: 'sportybet',
  functionName: 'place-bet',
  functionArgs: [uintCV(1), uintCV(0), uintCV(1000000)]
});
```

## Roadmap

### Phase 1 (Current)
- ✅ Basic market creation and betting
- ✅ Oracle resolution system
- ✅ Dynamic odds calculation
- ✅ Payout distribution

### Phase 2 (Future)
- 🔄 Multi-token support (SIP-010 tokens)
- 🔄 Automated market makers (AMM)
- 🔄 Liquidity provider rewards
- 🔄 Advanced market types

### Phase 3 (Future)
- 🔄 Cross-chain oracle integration
- 🔄 Governance token for decentralized oracles
- 🔄 Insurance pools for oracle failures
- 🔄 Mobile SDK for easy integration

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This smart contract is for educational and demonstration purposes. Users should conduct their own security audits before using in production. Gambling regulations vary by jurisdiction - ensure compliance with local laws before deployment.