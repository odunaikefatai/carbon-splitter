# Carbon Splitter

A Clarity smart contract for automatically splitting carbon credit payments between multiple beneficiaries on the Stacks blockchain. This contract enables transparent and automated distribution of carbon credit revenues according to predefined percentage allocations.

## Overview

Carbon Splitter is designed to facilitate the fair and transparent distribution of carbon credit payments among multiple stakeholders. The contract owner can configure beneficiaries with specific percentage shares, and all payments are automatically distributed according to these allocations.

## Features

- **Multi-Beneficiary Support**: Configure up to 50 beneficiaries with custom percentage allocations
- **Flexible Payment Distribution**: Two payment methods - direct split from sender or receive-and-split from contract
- **Precision Allocation**: Uses basis points (10,000 = 100%) for precise percentage calculations
- **Owner-Controlled**: Only the contract owner can add, update, or remove beneficiaries
- **Payment Tracking**: Records total amount received by each beneficiary
- **Validation & Safety**: Built-in checks for percentage limits, duplicate beneficiaries, and transfer failures
- **Transparency**: Read-only functions to query beneficiary information and calculate shares

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Token**: STX (microSTX)
- **Percentage Scale**: 10,000 basis points (1 basis point = 0.01%)
- **Maximum Beneficiaries**: 50
- **Clarity Version**: 3
- **Epoch**: Latest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [npm](https://www.npmjs.com/) - Node package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-splitter
```

2. Navigate to the contract directory:
```bash
cd carbon-splitter_contract
```

3. Install dependencies for testing:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Adding Beneficiaries

Add beneficiaries with their percentage allocations (in basis points):

```clarity
;; Add a beneficiary with 25% share (2500 basis points)
(contract-call? .carbon-splitter add-beneficiary 'ST1BENEFICIARY1... u2500)

;; Add another beneficiary with 30% share (3000 basis points)
(contract-call? .carbon-splitter add-beneficiary 'ST2BENEFICIARY2... u3000)

;; Add a third beneficiary with 45% share (4500 basis points)
(contract-call? .carbon-splitter add-beneficiary 'ST3BENEFICIARY3... u4500)
```

### Updating Beneficiary Percentage

Change an existing beneficiary's allocation:

```clarity
;; Update beneficiary to 35% share (3500 basis points)
(contract-call? .carbon-splitter update-beneficiary-percentage 'ST1BENEFICIARY1... u3500)
```

### Removing a Beneficiary

Remove a beneficiary from the split:

```clarity
(contract-call? .carbon-splitter remove-beneficiary 'ST1BENEFICIARY1...)
```

### Splitting Payments

**Method 1: Direct Split from Sender**

The payment is directly split and transferred from the caller to beneficiaries:

```clarity
;; Split 1,000,000 microSTX (1 STX) among all beneficiaries
(contract-call? .carbon-splitter split-payment u1000000)
```

**Method 2: Receive and Split**

The payment is first sent to the contract, then distributed to beneficiaries:

```clarity
;; Send 1,000,000 microSTX (1 STX) to contract and split
(contract-call? .carbon-splitter receive-and-split u1000000)
```

### Querying Information

```clarity
;; Get information about a specific beneficiary
(contract-call? .carbon-splitter get-beneficiary-info 'ST1BENEFICIARY1...)

;; Get total percentage allocated
(contract-call? .carbon-splitter get-total-percentage-allocated)

;; Get number of beneficiaries
(contract-call? .carbon-splitter get-beneficiary-count)

;; Get list of all beneficiaries
(contract-call? .carbon-splitter get-all-beneficiaries)

;; Calculate share for a beneficiary given an amount
(contract-call? .carbon-splitter calculate-share u1000000 'ST1BENEFICIARY1...)

;; Get contract owner
(contract-call? .carbon-splitter get-owner)
```

## Contract Functions Documentation

### Public Functions

#### `add-beneficiary`
```clarity
(define-public (add-beneficiary (beneficiary principal) (percentage uint)))
```
Adds a new beneficiary with a specific percentage share.

**Parameters:**
- `beneficiary`: Principal address of the beneficiary
- `percentage`: Percentage share in basis points (e.g., 2500 = 25%)

**Requirements:**
- Caller must be contract owner
- Percentage must be greater than 0
- Total allocated percentage cannot exceed 10,000 (100%)
- Beneficiary must not already exist
- Maximum 50 beneficiaries allowed

**Returns:** `(ok true)` on success

---

#### `update-beneficiary-percentage`
```clarity
(define-public (update-beneficiary-percentage (beneficiary principal) (new-percentage uint)))
```
Updates an existing beneficiary's percentage share.

**Parameters:**
- `beneficiary`: Principal address of the beneficiary
- `new-percentage`: New percentage share in basis points

**Requirements:**
- Caller must be contract owner
- Beneficiary must exist
- New percentage must be greater than 0
- Total allocated percentage cannot exceed 10,000 (100%)

**Returns:** `(ok true)` on success

---

#### `remove-beneficiary`
```clarity
(define-public (remove-beneficiary (beneficiary principal)))
```
Removes a beneficiary from the split.

**Parameters:**
- `beneficiary`: Principal address of the beneficiary to remove

**Requirements:**
- Caller must be contract owner
- Beneficiary must exist

**Returns:** `(ok true)` on success

---

#### `split-payment`
```clarity
(define-public (split-payment (amount uint)))
```
Splits a payment directly from the sender to all beneficiaries according to their percentage shares.

**Parameters:**
- `amount`: Amount in microSTX to split among beneficiaries

**Requirements:**
- Amount must be greater than 0
- At least one beneficiary must be configured
- Sender must have sufficient STX balance

**Returns:** `(ok true)` on success

---

#### `receive-and-split`
```clarity
(define-public (receive-and-split (amount uint)))
```
Receives payment to the contract first, then distributes to all beneficiaries according to their percentage shares.

**Parameters:**
- `amount`: Amount in microSTX to split among beneficiaries

**Requirements:**
- Amount must be greater than 0
- At least one beneficiary must be configured
- Sender must have sufficient STX balance

**Returns:** `(ok true)` on success

---

### Read-Only Functions

#### `get-beneficiary-info`
```clarity
(define-read-only (get-beneficiary-info (beneficiary principal)))
```
Retrieves information about a specific beneficiary.

**Parameters:**
- `beneficiary`: Principal address to query

**Returns:** Optional tuple containing:
- `percentage`: Beneficiary's percentage share in basis points
- `total-received`: Total amount received by the beneficiary in microSTX

---

#### `get-total-percentage-allocated`
```clarity
(define-read-only (get-total-percentage-allocated))
```
Returns the total percentage allocated across all beneficiaries.

**Returns:** `(ok uint)` - Total percentage in basis points

---

#### `get-beneficiary-count`
```clarity
(define-read-only (get-beneficiary-count))
```
Returns the number of configured beneficiaries.

**Returns:** `(ok uint)` - Number of beneficiaries

---

#### `get-all-beneficiaries`
```clarity
(define-read-only (get-all-beneficiaries))
```
Returns a list of all beneficiary principals.

**Returns:** `(ok (list 50 principal))` - List of beneficiary addresses

---

#### `calculate-share`
```clarity
(define-read-only (calculate-share (amount uint) (beneficiary principal)))
```
Calculates the share amount for a specific beneficiary given a total amount.

**Parameters:**
- `amount`: Total amount to split
- `beneficiary`: Principal address of beneficiary

**Returns:** `(ok uint)` - Calculated share amount in microSTX

---

#### `get-owner`
```clarity
(define-read-only (get-owner))
```
Returns the contract owner's principal address.

**Returns:** `(ok principal)` - Owner's address

---

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR_INVALID_PERCENTAGE | Percentage value is invalid (must be > 0) |
| u102 | ERR_BENEFICIARY_NOT_FOUND | Beneficiary does not exist |
| u103 | ERR_TOTAL_PERCENTAGE_EXCEEDED | Total allocated percentage exceeds 100% |
| u104 | ERR_NO_BENEFICIARIES | No beneficiaries configured |
| u105 | ERR_INVALID_AMOUNT | Amount is invalid (must be > 0) |
| u106 | ERR_TRANSFER_FAILED | STX transfer failed |
| u107 | ERR_BENEFICIARY_ALREADY_EXISTS | Beneficiary already exists |
| u108 | ERR_MAX_BENEFICIARIES_REACHED | Maximum number of beneficiaries (50) reached |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd carbon-splitter_contract
clarinet console
```

2. Deploy the contract (automatic in console mode)

3. Interact with the contract:
```clarity
(contract-call? .carbon-splitter add-beneficiary 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u5000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production configuration

2. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

**Important:** Ensure thorough testing on testnet before mainnet deployment. The contract owner is set to the deploying address (`tx-sender`) and cannot be changed.

## Testing

Run the test suite:

```bash
cd carbon-splitter_contract
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Watch mode for continuous testing during development:

```bash
npm run test:watch
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can add, update, or remove beneficiaries
- The contract owner is immutably set to `tx-sender` at deployment time
- No mechanism exists to transfer ownership

### Payment Distribution
- Payments are distributed using integer division, which may result in minor rounding (truncation)
- Due to rounding, the sum of distributed amounts may be slightly less than the total amount
- Use basis points (10,000 = 100%) for precise percentage allocations

### Validation Checks
- Total percentage allocation cannot exceed 100% (10,000 basis points)
- Individual percentages must be greater than 0
- Maximum of 50 beneficiaries can be configured
- Duplicate beneficiaries are prevented
- All transfers are validated and will fail gracefully if insufficient balance

### Best Practices
1. **Test Thoroughly**: Always test percentage allocations on testnet before mainnet deployment
2. **Verify Beneficiaries**: Double-check beneficiary addresses before adding them
3. **Monitor Allocations**: Regularly verify total percentage allocated equals 100% for optimal distribution
4. **Plan for Rounding**: Be aware that integer division may cause small rounding differences
5. **Audit Before Deployment**: Have the contract audited by security professionals before production use
6. **Immutable Owner**: Remember that the contract owner cannot be changed after deployment

### Known Limitations
- Integer division rounding may result in dust amounts remaining undistributed
- No mechanism to recover funds sent directly to the contract address (use `receive-and-split` instead)
- Beneficiary removal does not redistribute their share automatically
- No pause or emergency stop mechanism
- Contract owner cannot be transferred or updated

## License

This project is licensed under the ISC License.

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue on the project repository.
