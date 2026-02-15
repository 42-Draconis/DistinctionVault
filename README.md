# DistinctionVault

A Clarity smart contract for excellence recognition, industry distinction, and professional milestone acknowledgment on the Stacks blockchain. DistinctionVault enables transparent nomination aggregation, community-driven voting, and laureate selection for professional achievements.

## Overview

DistinctionVault provides a decentralized platform for recognizing professional excellence through distinction categories, community nominations, and transparent voting mechanisms. Organizations and communities can create distinction categories, nominate deserving individuals, and collectively select laureates through an open voting process.

## Features

- **Distinction Creation**: Create customizable distinction categories with descriptions and voting durations
- **Nomination System**: Community-driven nomination process with detailed reasons and achievement documentation
- **Transparent Voting**: Open and verifiable voting mechanism with vote tracking
- **Laureate Selection**: Democratic selection of winners based on community votes
- **User Statistics**: Comprehensive tracking of user participation (nominations received/made, votes cast, laureate status)
- **Access Control**: Role-based permissions for distinction creators and participants
- **Anti-Self-Nomination**: Built-in prevention of self-nominations to maintain integrity
- **Voting Period Management**: Configurable voting windows with automatic enforcement
- **Historical Records**: Permanent on-chain record of all distinctions, nominations, and laureates

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Distinctions**
- Unique distinction categories with names and descriptions
- Creator-controlled with activation status
- Configurable voting periods
- Block height-based timing

**Nominations**
- Links nominees to specific distinctions
- Includes nominator, reason, and achievements
- Real-time vote count tracking
- Laureate selection status

**Votes**
- One vote per user per nomination
- Immutable voting records
- Timestamp tracking

**Laureates**
- Winners of each distinction category
- Historical record with vote totals
- Associated nomination references

**User Statistics**
- Nominations received and made
- Total votes cast
- Laureate count

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DistinctionVault
```

2. Navigate to the contract directory:
```bash
cd DistinctionVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Distinction

```clarity
(contract-call? .DistinctionVault create-distinction
    "Innovation Leader 2026"
    u"Recognizing outstanding innovation in blockchain technology"
    u1000  ;; voting duration in blocks
)
```

### Nominating a Candidate

```clarity
(contract-call? .DistinctionVault nominate
    u1  ;; distinction-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nominee principal
    u"Exceptional contributions to DeFi protocols"
    u"Led development of three major protocols, published research papers, mentored 10+ developers"
)
```

### Opening Voting

```clarity
(contract-call? .DistinctionVault open-voting
    u1    ;; distinction-id
    u500  ;; duration in blocks
)
```

### Casting a Vote

```clarity
(contract-call? .DistinctionVault vote
    u1  ;; nomination-id
)
```

### Closing Voting and Selecting Laureate

```clarity
(contract-call? .DistinctionVault close-voting
    u1  ;; distinction-id
    u1  ;; winning-nomination-id
)
```

### Querying Information

```clarity
;; Get distinction details
(contract-call? .DistinctionVault get-distinction u1)

;; Get nomination details
(contract-call? .DistinctionVault get-nomination u1)

;; Check if user has voted
(contract-call? .DistinctionVault has-voted u1 tx-sender)

;; Get laureate information
(contract-call? .DistinctionVault get-laureate u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get user statistics
(contract-call? .DistinctionVault get-user-stats tx-sender)

;; Get contract information
(contract-call? .DistinctionVault get-contract-info)
```

## Contract Functions

### Public Functions

#### create-distinction
```clarity
(define-public (create-distinction
    (name (string-ascii 100))
    (description (string-utf8 500))
    (voting-duration uint)))
```
Creates a new distinction category. Returns the distinction ID.

**Parameters:**
- `name`: Distinction category name (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `voting-duration`: Duration for voting period in blocks

**Returns:** `(ok uint)` with distinction ID

**Errors:**
- `err-invalid-input` (u104): Empty name or zero voting duration

#### nominate
```clarity
(define-public (nominate
    (distinction-id uint)
    (nominee principal)
    (reason (string-utf8 500))
    (achievements (string-utf8 1000))))
```
Nominates an individual for a distinction.

**Parameters:**
- `distinction-id`: Target distinction category
- `nominee`: Principal address of nominee
- `reason`: Reason for nomination (max 500 characters)
- `achievements`: Documented achievements (max 1000 characters)

**Returns:** `(ok uint)` with nomination ID

**Errors:**
- `err-not-found` (u101): Distinction does not exist
- `err-invalid-distinction` (u108): Distinction is inactive
- `err-invalid-input` (u104): Empty reason or self-nomination

#### open-voting
```clarity
(define-public (open-voting
    (distinction-id uint)
    (duration uint)))
```
Opens voting period for a distinction. Only callable by distinction creator.

**Parameters:**
- `distinction-id`: Target distinction
- `duration`: Voting period length in blocks

**Returns:** `(ok true)`

**Errors:**
- `err-not-found` (u101): Distinction does not exist
- `err-unauthorized` (u103): Caller is not distinction creator
- `err-invalid-distinction` (u108): Distinction is inactive
- `err-voting-open` (u106): Voting is already open
- `err-invalid-input` (u104): Zero duration

#### vote
```clarity
(define-public (vote
    (nomination-id uint)))
```
Casts a vote for a nomination.

**Parameters:**
- `nomination-id`: Target nomination

**Returns:** `(ok true)`

**Errors:**
- `err-not-found` (u101): Nomination does not exist
- `err-voting-closed` (u105): Voting period not active or expired
- `err-already-voted` (u107): User has already voted for this nomination

#### close-voting
```clarity
(define-public (close-voting
    (distinction-id uint)
    (winning-nomination-id uint)))
```
Closes voting and selects laureate. Only callable by distinction creator after voting period ends.

**Parameters:**
- `distinction-id`: Target distinction
- `winning-nomination-id`: Nomination with highest votes

**Returns:** `(ok true)`

**Errors:**
- `err-not-found` (u101): Distinction or nomination does not exist
- `err-unauthorized` (u103): Caller is not distinction creator
- `err-voting-closed` (u105): Voting is not open
- `err-voting-open` (u106): Voting period has not ended
- `err-invalid-input` (u104): Nomination does not match distinction

#### deactivate-distinction
```clarity
(define-public (deactivate-distinction
    (distinction-id uint)))
```
Deactivates a distinction category. Only callable by distinction creator.

**Parameters:**
- `distinction-id`: Target distinction

**Returns:** `(ok true)`

**Errors:**
- `err-not-found` (u101): Distinction does not exist
- `err-unauthorized` (u103): Caller is not distinction creator

### Read-Only Functions

#### get-distinction
```clarity
(define-read-only (get-distinction (distinction-id uint)))
```
Returns distinction details or none.

#### get-nomination
```clarity
(define-read-only (get-nomination (nomination-id uint)))
```
Returns nomination details or none.

#### has-voted
```clarity
(define-read-only (has-voted (nomination-id uint) (voter principal)))
```
Checks if a user has voted for a nomination.

#### get-laureate
```clarity
(define-read-only (get-laureate (distinction-id uint) (laureate principal)))
```
Returns laureate information for a distinction.

#### get-user-stats
```clarity
(define-read-only (get-user-stats (user principal)))
```
Returns user participation statistics.

#### get-contract-info
```clarity
(define-read-only (get-contract-info))
```
Returns contract metadata including next IDs and owner.

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .DistinctionVault get-contract-info)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure comprehensive testing is complete

2. Update deployment configuration for mainnet

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify contract deployment on Stacks Explorer

## Security Considerations

### Access Control
- Distinction creators have exclusive rights to open/close voting and deactivate their distinctions
- Only distinction creators can select laureates after voting concludes

### Input Validation
- All string inputs are length-bounded to prevent overflow attacks
- Voting duration and other numeric inputs are validated for positive values
- Principal addresses are validated through Clarity's type system

### Voting Integrity
- One vote per user per nomination enforced through map-based tracking
- Voting periods are strictly enforced using block height
- Self-nomination is prohibited to maintain fairness
- Votes cannot be changed or removed once cast

### Timing Security
- Voting periods are immutable once set
- Block height-based timing prevents timestamp manipulation
- Voting cannot be closed before the specified end block

### Best Practices
- Always verify distinction status before nominations
- Confirm voting period is active before casting votes
- Validate nomination belongs to correct distinction when closing voting
- Monitor block heights for voting period management
- Keep private keys secure for creator-restricted operations

### Known Limitations
- Laureate selection requires manual specification of winning nomination
- No automatic tie-breaking mechanism
- Distinction creators must manually manage voting lifecycle
- No built-in dispute resolution mechanism

## Testing

The project includes a comprehensive test suite using Vitest and Clarinet SDK.

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Run tests in watch mode
npm run test:watch
```

### Test Coverage

Tests should cover:
- Distinction creation and management
- Nomination submission and validation
- Voting mechanism and constraints
- Laureate selection process
- User statistics tracking
- Error handling and edge cases
- Access control enforcement

## Project Structure

```
DistinctionVault/
├── README.md
└── DistinctionVault_contract/
    ├── Clarinet.toml           # Clarinet configuration
    ├── package.json            # Node.js dependencies
    ├── tsconfig.json           # TypeScript configuration
    ├── vitest.config.js        # Test configuration
    ├── contracts/
    │   └── DistinctionVault.clar  # Main contract
    ├── tests/                  # Test files
    └── settings/               # Clarinet settings
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Reserved for future owner-only operations |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-exists | Resource already exists (reserved) |
| u103 | err-unauthorized | Caller lacks required permissions |
| u104 | err-invalid-input | Invalid input parameters |
| u105 | err-voting-closed | Voting period is not active |
| u106 | err-voting-open | Voting is already open or period not ended |
| u107 | err-already-voted | User has already voted for this nomination |
| u108 | err-invalid-distinction | Distinction is inactive or invalid |

## Use Cases

### Professional Associations
- Annual excellence awards
- Industry pioneer recognition
- Leadership distinction programs

### Corporate Recognition
- Employee of the month/year
- Innovation awards
- Milestone achievements

### Academic Institutions
- Distinguished alumni recognition
- Research excellence awards
- Teaching excellence honors

### Open Source Communities
- Contributor recognition
- Maintainer distinction
- Community leadership awards

### Industry Organizations
- Certification of excellence
- Best practices recognition
- Innovation leadership awards

## Contributing

Contributions are welcome! Please ensure:
- All tests pass before submitting pull requests
- New features include corresponding test coverage
- Code follows Clarity best practices
- Documentation is updated for new features

## License

[Specify your license here]

## Support

For issues, questions, or contributions, please [open an issue](link-to-issues) or contact the maintainers.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for professional recognition and excellence acknowledgment.
