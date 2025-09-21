# DeFiReputation

A comprehensive address reputation system smart contract for DeFi protocol interaction scoring and risk assessment on the Stacks blockchain.

## Description

DeFiReputation tracks and manages reputation scores for addresses based on their DeFi interactions, providing risk assessment capabilities for protocol participants. The system enables protocol developers and users to make informed decisions about counterparty risk by maintaining detailed interaction histories and dynamic reputation scores across multiple DeFi categories.

## Features

- **Multi-Category Scoring**: Track reputation across 5 key DeFi categories:
  - Lending protocols
  - Decentralized exchanges (DEX)
  - Yield farming
  - Liquidity provision
  - Governance participation

- **Dynamic Risk Assessment**: Automatic risk level calculation based on overall reputation scores
- **Interaction History**: Complete audit trail of all protocol interactions
- **Address Verification**: Manual verification system for trusted addresses
- **Weighted Scoring Algorithm**: Sophisticated scoring that weighs different categories appropriately
- **Access Control**: Role-based permissions for score updates and address verification
- **Real-time Updates**: Score updates reflect immediately in the blockchain state

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Score Range**: 0-1000 points per category
- **Risk Levels**: 5-tier system (Very Low, Low, Medium, High, Very High)
- **Default Score**: 500 points (Medium risk) for new addresses

### Score Weighting

The overall reputation score is calculated using the following weights:
- DEX interactions: 25%
- Liquidity provision: 25%
- Lending protocols: 20%
- Yield farming: 20%
- Governance participation: 10%

### Risk Level Thresholds

- **Very Low Risk**: 800+ points
- **Low Risk**: 600-799 points
- **Medium Risk**: 400-599 points
- **High Risk**: 200-399 points
- **Very High Risk**: 0-199 points

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- Node.js 16+ and npm

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DeFiReputation
```

2. Install dependencies:
```bash
cd DeFiReputation_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Deploy Contract

```clarity
;; Deploy with Clarinet
clarinet deploy --testnet
```

### Update Reputation Score

```clarity
;; Update a user's lending score after successful loan repayment
(contract-call? .DeFiReputation update-reputation-score
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; target address
  u1                                                ;; lending category
  50                                                ;; positive score change
  "Compound Finance"                                ;; protocol name
  "Successful loan repayment of 1000 USDC"        ;; interaction details
)
```

### Get Risk Assessment

```clarity
;; Check risk level for an address
(contract-call? .DeFiReputation get-risk-assessment
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)

;; Returns: {risk-level: u2, overall-score: u650, is-verified: false,
;;          recommendation: "CAUTION: Unverified address with good reputation"}
```

### Query Reputation Score

```clarity
;; Get complete reputation profile
(contract-call? .DeFiReputation get-reputation-score
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

## Contract Functions

### Public Functions

#### `update-reputation-score`
Updates reputation score for a specific category and address.

**Parameters:**
- `target-address` (principal): Address to update
- `category` (uint): Category ID (1-5)
- `score-change` (int): Score modification (-1000 to +1000)
- `protocol-name` (string-ascii 50): Name of the protocol
- `details` (string-ascii 200): Interaction description

**Access:** Contract owner or authorized updaters only

#### `set-authorized-updater`
Grants or revokes updater permissions to an address.

**Parameters:**
- `updater` (principal): Address to authorize/deauthorize
- `authorized` (bool): Authorization status

**Access:** Contract owner only

#### `verify-address`
Marks an address as verified, improving risk assessment.

**Parameters:**
- `target-address` (principal): Address to verify

**Access:** Contract owner or authorized updaters only

#### `toggle-contract-state`
Enables or disables the contract functionality.

**Access:** Contract owner only

### Read-Only Functions

#### `get-reputation-score`
Returns complete reputation data for an address.

#### `get-risk-assessment`
Returns risk level and recommendation for an address.

#### `get-interaction-history`
Retrieves specific interaction details.

#### `get-interaction-count`
Returns total number of interactions for an address.

#### `is-authorized-updater`
Checks if an address has update permissions.

#### `get-contract-stats`
Returns contract statistics and metadata.

#### `get-category-score`
Returns score for a specific category and address.

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure adequate STX balance for deployment
3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Setup

1. **Authorize Updaters**: Grant permissions to protocol contracts or trusted addresses:
```clarity
(contract-call? .DeFiReputation set-authorized-updater 'SP1PROTOCOL-ADDRESS true)
```

2. **Verify Initial Addresses**: Mark known good actors as verified:
```clarity
(contract-call? .DeFiReputation verify-address 'SP1TRUSTED-ADDRESS)
```

## Integration Guide

### For Protocol Developers

1. **Register as Authorized Updater**: Contact the contract owner to gain update permissions
2. **Implement Score Updates**: Update user scores after significant interactions:
   - Successful trades, loans, or yields: positive scores
   - Defaults, liquidations, or bad behavior: negative scores
3. **Check Risk Levels**: Query user risk before allowing high-value interactions

### For DeFi Applications

1. **Risk Filtering**: Use risk assessments to filter users or adjust parameters
2. **User Dashboards**: Display reputation scores to users
3. **Dynamic Pricing**: Adjust rates based on user reputation

## Security Considerations

### Access Control
- Only authorized updaters can modify reputation scores
- Contract owner has ultimate control over authorization
- Emergency pause functionality via contract state toggle

### Score Integrity
- All score changes are logged with full audit trail
- Scores are bounded to prevent overflow/underflow
- Historical interactions are immutable once recorded

### Best Practices
- Regularly audit authorized updater list
- Monitor for unusual score update patterns
- Implement multi-signature controls for critical operations
- Consider implementing time delays for significant score changes

### Known Limitations
- Scores are not automatically updated; require external protocol integration
- No built-in slashing mechanism for malicious updaters
- Limited to on-chain interactions only

## Error Codes

- `u100`: ERR_OWNER_ONLY - Function restricted to contract owner
- `u101`: ERR_INVALID_SCORE - Score value out of valid range
- `u102`: ERR_ADDRESS_NOT_FOUND - Address has no reputation record
- `u103`: ERR_INSUFFICIENT_PERMISSIONS - Caller lacks required permissions
- `u104`: ERR_INVALID_CATEGORY - Category ID not in valid range (1-5)
- `u110`: Contract disabled - Contract functionality is paused

## Testing

Run the test suite:
```bash
npm test
```

Generate coverage report:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC License - see LICENSE file for details

## Support

For questions, issues, or contributions, please open an issue on the project repository.