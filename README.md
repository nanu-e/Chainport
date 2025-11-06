# Chainport

## Overview

**Chainport** is a SIP-009 compliant NFT marketplace contract built on the Stacks blockchain. It enables the minting, transfer, and trading of non-fungible tokens (NFTs) while integrating marketplace features such as asset listing, purchasing, commission handling, and market pause functionality.

## Key Features

* **SIP-009 Trait Implementation**: Implements the standard NFT trait for interoperability.
* **Minting**: Users can create NFTs with custom metadata URIs.
* **Ownership & Transfers**: NFT ownership and transfers follow SIP-009 compliance.
* **Marketplace**:

  * List and unlist NFTs for sale.
  * Purchase NFTs with STX tokens.
  * Automatic commission deduction on sales.
* **Admin Controls**:

  * Pause or resume marketplace activity.
  * Adjust commission percentage.
  * Protect against unauthorized or invalid operations.

## Core Components

### Data Structures

* **NFT Definition**:

  * `premium-nft`: Core NFT type with a unique token ID.
* **Maps**:

  * `asset-metadata`: Stores NFT owner, URI, and minter information.
  * `asset-listings`: Contains listing cost, vendor, and deadline details.
* **Data Variables**:

  * `current-token-id`: Tracks the most recently minted token.
  * `market-paused`: Boolean toggle for enabling/disabling marketplace activity.
  * `market-commission`: Admin-defined commission percentage (basis points).

### Error Codes

| Error Code | Description                   |
| ---------- | ----------------------------- |
| `u100`     | Unauthorized admin access     |
| `u101`     | Caller is not the asset owner |
| `u102`     | Asset not found               |
| `u103`     | Listing not found             |
| `u104`     | Insufficient balance          |
| `u105`     | Invalid amount                |
| `u106`     | Market paused                 |
| `u997`     | Invalid expiry                |
| `u998`     | Empty metadata URI            |
| `u999`     | Invalid recipient             |

## Functions

### Public Functions

* `transfer (asset-id from to)` – Transfers NFT ownership.
* `mint (uri)` – Mints a new NFT with metadata.
* `list-asset (asset-id cost deadline)` – Lists an NFT for sale.
* `unlist-asset (asset-id)` – Removes NFT from listings.
* `purchase-asset (asset-id)` – Purchases an NFT and transfers STX to the vendor.
* `set-market-commission (new-commission)` – Updates marketplace commission.
* `toggle-market-pause` – Toggles marketplace availability.
* `update-deadline (asset-id new-deadline)` – Extends listing validity.

### Read-Only Functions

* `get-asset-metadata (asset-id)` – Retrieves metadata of an NFT.
* `get-asset-listing (asset-id)` – Fetches listing details.
* `get-owner (asset-id)` – Returns NFT owner.
* `get-last-token-id` – Provides the last minted token ID.
* `get-token-uri (asset-id)` – Returns the metadata URI for an NFT.

## Access Control

* Only the admin (defined by `admin-address`) can:

  * Set market commission.
  * Toggle the marketplace state.

## Usage Flow

1. **Minting**: A user mints an NFT with metadata.
2. **Listing**: The owner lists the NFT for sale.
3. **Purchasing**: Another user purchases the NFT using STX.
4. **Commission Handling**: The contract deducts a small fee and transfers it to the admin.
5. **Transfer**: Ownership of the NFT moves from seller to buyer.

## Notes

* The contract includes multiple safety checks to prevent unauthorized actions.
* The marketplace can be paused to prevent operations during maintenance or emergencies.
* Commission is handled in basis points (1% = 100 points).
