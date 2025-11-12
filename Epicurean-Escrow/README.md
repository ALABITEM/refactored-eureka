# RecipeVault

A decentralized secret recipe protection system built on the Stacks blockchain for safeguarding culinary masterpieces with immutable timestamps and cryptographic verification.

## Overview

RecipeVault is a smart contract that enables chefs and culinary creators to permanently protect their secret recipes on the blockchain. Each recipe is secured with a unique cryptographic hash, creating an immutable proof of creation and ownership.

## Features

- Protect individual secret recipes with cryptographic hashes
- Batch protect multiple recipes in a single transaction
- Update dish names by the original creator
- Track chef statistics and recipe counts
- Admin controls for cost management and kitchen operations
- Fee management with withdrawal controls

## Constants

- `HEAD_CHEF`: Contract deployer with administrative privileges
- `ERR_NOT_AUTHORIZED`: Unauthorized access attempt
- `ERR_RECIPE_PROTECTED`: Recipe already protected
- `ERR_RECIPE_NOT_EXISTS`: Recipe not found
- `ERR_INVALID_HASH`: Invalid hash format
- `ERR_COST_ERROR`: Cost validation error
- `ERR_TRANSFER_ERROR`: Payment processing error
- `ERR_INVALID_DISH_NAME`: Invalid dish name format
- `ERR_INSUFFICIENT_BALANCE`: Insufficient contract balance

## Data Structures

### recipe-vault
Stores protected recipe records with the following properties:
- `chef`: Principal of the recipe creator
- `protected-time`: Unix timestamp of protection
- `blockchain-block`: Block height at protection
- `dish-name`: ASCII dish name (max 256 characters)
- `protection-fee`: Fee paid for protection

### chef-portfolio
Tracks recipe counts per chef:
- `recipe-total`: Total number of protected recipes

### recipe-creator
Maps recipe hashes to their original creators

## Public Functions

### protect-recipe
Protect a single secret recipe in the vault.

**Parameters:**
- `recipe-hash` (buff 32): 32-byte cryptographic hash
- `dish-name` (string-ascii 256): Dish name

**Fee:** 2.5 STX (configurable)

**Returns:** Recipe details including hash, chef, timestamp, and block height

**Example:**
```clarity
(contract-call? .recipe-vault protect-recipe 0x5678...efab "Grandma's Secret Chocolate Cake")
```

### verify-recipe
Verify if a recipe is protected and retrieve its details.

**Parameters:**
- `recipe-hash` (buff 32): 32-byte cryptographic hash

**Returns:** Recipe entry or error if not found

### update-dish-name
Update the name of an existing recipe. Only the original creator can update.

**Parameters:**
- `recipe-hash` (buff 32): 32-byte cryptographic hash
- `new-name` (string-ascii 256): New dish name

**Returns:** Boolean success indicator

### protect-cookbook
Batch protect up to 10 secret recipes in a single transaction.

**Parameters:**
- `hash-list` (list 10 (buff 32)): List of recipe hashes
- `name-list` (list 10 (string-ascii 256)): List of dish names

**Fee:** 2.5 STX per recipe

**Returns:** List of protection results

## Admin Functions

### modify-protection-cost
Adjust the protection fee. Head chef only.

**Parameters:**
- `new-cost` (uint): New fee in microSTX

### toggle-kitchen
Open or close the kitchen for new recipe protections. Head chef only.

**Parameters:**
- `active` (bool): Kitchen status

### withdraw-fees
Withdraw accumulated protection fees. Head chef only.

**Parameters:**
- `amount` (uint): Amount to withdraw in microSTX
- `receiver` (principal): Recipient address

**Note:** Receiver cannot be the head chef.

## Read-Only Functions

### fetch-recipe-info
Retrieve complete details of a protected recipe.

**Parameters:**
- `recipe-hash` (buff 32): Recipe identifier

### get-recipe-creator
Get the original creator of a recipe.

**Parameters:**
- `recipe-hash` (buff 32): Recipe identifier

### is-recipe-protected
Check if a recipe hash is already protected.

**Parameters:**
- `recipe-hash` (buff 32): Recipe identifier

**Returns:** Boolean

### get-chef-recipes
Get the total number of recipes protected by a chef.

**Parameters:**
- `chef` (principal): Chef address

### get-protection-cost
Get the current protection fee in microSTX.

### get-total-protected
Get the total number of recipes protected.

### is-kitchen-active
Check if the kitchen is currently accepting new protections.

### get-kitchen-overview
Get comprehensive kitchen statistics including head chef, total recipes, current cost, and active status.

### get-contract-balance
Get the current STX balance of the contract.

### is-valid-hash
Validate hash format (32 bytes, non-empty).

**Parameters:**
- `recipe-hash` (buff 32): Hash to validate

### is-valid-dish-name
Validate dish name format (1-256 characters).

**Parameters:**
- `dish-name` (string-ascii 256): Dish name to validate

### get-chef-stats
Get chef statistics including total recipes and investment.

**Parameters:**
- `chef` (principal): Chef address

## Usage Example

```clarity
;; Protect a secret recipe
(contract-call? .recipe-vault protect-recipe 
  0xdef09876543210def09876543210def09876543210def09876543210def09876
  "Secret Truffle Risotto")

;; Verify the recipe
(contract-call? .recipe-vault verify-recipe
  0xdef09876543210def09876543210def09876543210def09876543210def09876)

;; Check chef statistics
(contract-call? .recipe-vault get-chef-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Update dish name
(contract-call? .recipe-vault update-dish-name
  0xdef09876543210def09876543210def09876543210def09876543210def09876
  "Award-Winning Secret Truffle Risotto")
```

## Validation Rules

### Recipe Hash
- Must be exactly 32 bytes
- Must not be empty
- Must be unique (not already protected)

### Dish Name
- Must be 1-256 ASCII characters
- Cannot be empty
- No special format restrictions

### Fees
- Default: 2.5 STX (2,500,000 microSTX)
- Must be positive
- Automatically collected on protection

## Security Considerations

- Only the head chef can modify costs and kitchen status
- Only recipe creators can update their dish names
- Recipe hashes are immutable once protected
- Contract balance withdrawals require head chef authorization
- Receiver of fee withdrawals cannot be the head chef

## Use Cases

- Protecting family recipes with proof of creation
- Establishing intellectual property rights for culinary creations
- Timestamping recipe development for patent purposes
- Building a verifiable portfolio of culinary innovations
- Securing trade secrets for restaurants and food businesses

## Deployment

Deploy the contract to the Stacks blockchain using Clarinet or Stacks CLI:

```bash
clarinet deployments apply --network testnet
```

## Testing

Use Clarinet for local testing:

```bash
clarinet test
clarinet console
```