# PredictSTX

A decentralized binary options prediction market built on the Stacks blockchain using Clarity smart contracts. PredictSTX enables users to create and participate in prediction markets for crypto prices, events, and any binary outcome scenarios.

## Overview

PredictSTX provides a trustless platform where users can:
- Create custom prediction markets with binary outcomes (YES/NO)
- Place bets on market outcomes using STX tokens
- Earn proportional rewards based on the winning pool
- Resolve markets through a transparent mechanism

The smart contract handles all fund management, position tracking, and payout calculations automatically, ensuring fair and transparent market operations.

## Features

- **Decentralized Market Creation**: Anyone can create a prediction market with custom title, description, and duration
- **Binary Outcome Betting**: Users can bet on YES or NO outcomes for any market
- **Automated Payout System**: Winners receive proportional payouts based on their share of the winning pool
- **Platform Fee Structure**: 2% platform fee on total pool size to sustain the protocol
- **Expiry-Based Resolution**: Markets have defined expiry blocks for time-limited predictions
- **Creator Controls**: Market creators can resolve markets before expiry or close inactive markets
- **Position Tracking**: Complete tracking of user positions across all markets
- **Claim Management**: One-time claim system to prevent double-claiming
- **Minimum Bet Protection**: 1 STX minimum bet requirement to prevent spam

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Version**: 1.0.0
- **Contract Name**: PredictSTX

### Key Parameters
- **Minimum Bet Amount**: 1,000,000 micro-STX (1 STX)
- **Platform Fee**: 2% of total pool
- **Market Resolution**: Creator-controlled or post-expiry open resolution

### Error Codes
- `u100` - Owner-only operation
- `u101` - Market not found
- `u102` - Market closed
- `u103` - Market already resolved
- `u104` - Insufficient bet amount
- `u105` - Market not resolved
- `u106` - No position found
- `u107` - Market expired
- `u108` - Market not expired
- `u109` - Invalid outcome
- `u110` - Already claimed

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v14 or higher)
- Git

### Setup Instructions

1. Clone the repository:
```bash
git clone https://github.com/yourusername/PredictSTX.git
cd PredictSTX
```

2. Navigate to the contract directory:
```bash
cd PredictSTX_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

5. Run contract tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Market

```clarity
;; Create a prediction market for "Will BTC reach $100k by block 1000000?"
(contract-call? .PredictSTX create-market
    "BTC to $100k"
    "Will Bitcoin reach $100,000 USD by block 1000000?"
    u10000)  ;; Duration in blocks (approximately 69 days)
```

### Placing a Bet

```clarity
;; Bet 5 STX on YES outcome for market ID 0
(contract-call? .PredictSTX place-bet
    u0           ;; market-id
    true         ;; outcome (true = YES, false = NO)
    u5000000)    ;; amount in micro-STX (5 STX)

;; Bet 3 STX on NO outcome for market ID 0
(contract-call? .PredictSTX place-bet
    u0           ;; market-id
    false        ;; outcome (false = NO)
    u3000000)    ;; amount in micro-STX (3 STX)
```

### Resolving a Market

```clarity
;; Resolve market ID 0 with YES as the winning outcome
(contract-call? .PredictSTX resolve-market
    u0      ;; market-id
    true)   ;; winning-outcome (true = YES won)
```

### Claiming Winnings

```clarity
;; Claim winnings from market ID 0
(contract-call? .PredictSTX claim-winnings u0)
```

### Querying Market Information

```clarity
;; Get market details
(contract-call? .PredictSTX get-market u0)

;; Get user position
(contract-call? .PredictSTX get-position u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Calculate potential payout
(contract-call? .PredictSTX calculate-potential-payout u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total markets created
(contract-call? .PredictSTX get-market-nonce)

;; Get platform fee percentage
(contract-call? .PredictSTX get-platform-fee)
```

## Contract Functions Documentation

### Public Functions

#### create-market
Creates a new prediction market.

**Parameters:**
- `title` (string-ascii 256): Market title
- `description` (string-ascii 512): Detailed market description
- `duration-blocks` (uint): Number of blocks until market expiry

**Returns:** `(response uint uint)` - Market ID on success

**Access:** Any user

---

#### place-bet
Places a bet on a specific market outcome.

**Parameters:**
- `market-id` (uint): ID of the target market
- `outcome` (bool): true for YES, false for NO
- `amount` (uint): Bet amount in micro-STX (minimum 1 STX)

**Returns:** `(response bool uint)` - Success status

**Access:** Any user (market must be active and not expired)

---

#### resolve-market
Resolves a market with the winning outcome.

**Parameters:**
- `market-id` (uint): ID of the market to resolve
- `winning-outcome` (bool): true if YES won, false if NO won

**Returns:** `(response bool uint)` - Success status

**Access:**
- Market creator (before expiry)
- Any user (after expiry)

---

#### claim-winnings
Claims winnings from a resolved market.

**Parameters:**
- `market-id` (uint): ID of the resolved market

**Returns:** `(response uint uint)` - Payout amount on success

**Access:** Any user with a winning position

---

#### close-market
Closes a market to prevent new bets (only if not resolved).

**Parameters:**
- `market-id` (uint): ID of the market to close

**Returns:** `(response bool uint)` - Success status

**Access:** Market creator only

---

### Read-Only Functions

#### get-market
Retrieves market details.

**Parameters:**
- `market-id` (uint): Market ID

**Returns:** `(optional {creator, title, description, expiry-block, resolved, winning-outcome, total-yes-amount, total-no-amount, is-active})`

---

#### get-position
Retrieves user position in a market.

**Parameters:**
- `market-id` (uint): Market ID
- `user` (principal): User address

**Returns:** `(optional {yes-amount, no-amount, claimed})`

---

#### get-market-nonce
Returns total number of markets created.

**Returns:** `(response uint uint)` - Market count

---

#### get-platform-fee
Returns current platform fee percentage.

**Returns:** `(response uint uint)` - Fee percentage

---

#### calculate-potential-payout
Calculates potential payouts for both outcomes.

**Parameters:**
- `market-id` (uint): Market ID
- `user` (principal): User address

**Returns:** `(response {yes-payout: uint, no-payout: uint} uint)`

---

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
::deploy_contract PredictSTX
```

3. Interact with the contract using the console commands.

### Testnet Deployment

1. Configure your testnet wallet in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. **IMPORTANT**: Thoroughly audit the contract before mainnet deployment

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify deployment and contract address on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Verification

1. Verify contract source code on Stacks Explorer
2. Test all functions with small amounts first
3. Monitor contract interactions and events
4. Document the deployed contract address for users

## Payout Calculation

The payout system works as follows:

1. **Total Pool**: Sum of all YES and NO bets
2. **Platform Fee**: 2% deducted from total pool
3. **Net Pool**: Total pool minus platform fee
4. **User Share**: (Net Pool × User Winning Amount) ÷ Total Winning Pool

### Example Calculation

```
Market: "Will BTC reach $100k?"
Total YES bets: 100 STX
Total NO bets: 50 STX
Total Pool: 150 STX
Platform Fee (2%): 3 STX
Net Pool: 147 STX

If YES wins and you bet 20 STX on YES:
Your Share = (147 × 20) ÷ 100 = 29.4 STX

Profit = 29.4 - 20 = 9.4 STX (47% return)
```

## Security Notes

### Auditing
- This contract has NOT been professionally audited
- Use at your own risk, especially on mainnet
- Consider getting a professional audit before handling significant funds

### Known Considerations

1. **Market Resolution Trust**: Market creators can resolve markets before expiry. Choose trustworthy market creators or wait for post-expiry community resolution.

2. **Oracle Dependency**: The contract does not integrate external oracles. Resolution depends on honest reporting by creators or community consensus.

3. **No Dispute Mechanism**: Once resolved, markets cannot be disputed. Ensure resolution accuracy before claiming.

4. **Block Height Timing**: Market expiry is based on block height, which approximates time but is not exact.

5. **Platform Fee Changes**: The platform fee is currently hardcoded at 2% and cannot be changed post-deployment.

### Best Practices

- **Start Small**: Test with minimal amounts before scaling up
- **Verify Markets**: Check market details, creator, and expiry before betting
- **Monitor Expiry**: Track block heights to know when markets expire
- **Claim Promptly**: Claim winnings after resolution to avoid forgetting
- **Read Descriptions**: Ensure market descriptions are clear and unambiguous

### Security Checklist for Users

- [ ] Verify contract address before interacting
- [ ] Check market expiry block height
- [ ] Confirm bet amount before transaction
- [ ] Ensure market is active and not resolved
- [ ] Review market creator's history (if available)
- [ ] Understand the payout calculation
- [ ] Never bet more than you can afford to lose

## Data Structures

### Market Structure
```clarity
{
    creator: principal,              ;; Market creator address
    title: (string-ascii 256),       ;; Market title
    description: (string-ascii 512), ;; Market description
    expiry-block: uint,              ;; Block height when market expires
    resolved: bool,                  ;; Resolution status
    winning-outcome: (optional bool),;; Winning outcome (if resolved)
    total-yes-amount: uint,          ;; Total STX bet on YES
    total-no-amount: uint,           ;; Total STX bet on NO
    is-active: bool                  ;; Active status
}
```

### Position Structure
```clarity
{
    yes-amount: uint,  ;; User's total YES bets in micro-STX
    no-amount: uint,   ;; User's total NO bets in micro-STX
    claimed: bool      ;; Whether winnings have been claimed
}
```

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

### Adding New Tests

Create test files in the `tests/` directory following Clarinet's testing framework.

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is open-source and available under the MIT License.

## Disclaimer

This smart contract is provided "as is" without warranty of any kind. Users interact with the contract at their own risk. The developers are not responsible for any losses incurred through the use of this contract. Always conduct your own research and consider getting professional advice before participating in prediction markets.

## Contact

For questions, issues, or suggestions, please open an issue on GitHub.

---

**Built on Stacks | Powered by Clarity**
