# GenomicDataExchange: Decentralized Genomic Research Data Marketplace

A blockchain-based platform enabling secure, privacy-preserving exchange of genomic datasets between data contributors and research institutions with built-in quality assurance, transparent pricing, reputation systems, and automated royalty distribution for advancing collaborative genomic research while protecting participant privacy and data ownership rights.

## Overview

The GenomicDataExchange smart contract provides a decentralized marketplace for genomic research data. It facilitates secure transactions between dataset owners and researchers while maintaining data privacy through cryptographic hashes and metadata references.

## Key Features

- **Decentralized Data Marketplace**: Enables direct transactions between genomic data providers and researchers
- **Privacy Protection**: Uses cryptographic hashes to represent datasets without exposing raw data
- **Quality Assurance**: Built-in review and rating system for dataset quality validation
- **Reputation System**: Tracks user contributions, purchases, and verification status
- **Automated Payments**: Direct STX transfers with configurable commission rates
- **Administrative Controls**: Platform management tools for verification and moderation

## Architecture

### Core Data Structures

1. **Genomic Datasets**: Main registry of available datasets with metadata, pricing, and ownership
2. **User Profiles**: Reputation tracking, earnings, and institutional verification
3. **Access Grants**: Permission records for dataset access and research purposes
4. **Dataset Reviews**: Quality ratings and feedback from researchers
5. **Analytics**: Revenue tracking, popularity metrics, and activity monitoring

### Key Constants

- Default commission rate: 8%
- Maximum commission rate: 25%
- Minimum dataset price: 1,000 microSTX
- Quality scores: 1-5 scale
- Maximum dataset ID: 99,999,999

## Functions

### Dataset Management

#### register-genomic-dataset
Registers a new genomic dataset in the marketplace.

**Parameters:**
- `data-fingerprint`: 32-byte cryptographic hash of the dataset
- `metadata-location`: URI pointing to dataset metadata (max 512 chars)
- `dataset-price`: Price in microSTX (minimum 1,000)
- `category`: Research category (max 100 chars)
- `access-tier`: Access level description (max 30 chars)
- `sample-size`: Number of samples in dataset
- `sequencing-technology`: Sequencing method description (max 150 chars)
- `research-purpose`: Intended research applications (max 300 chars)

**Returns:** New dataset ID

#### update-dataset-price
Allows dataset owners to modify pricing.

**Parameters:**
- `dataset-id`: Target dataset identifier
- `new-price`: New price in microSTX

#### toggle-dataset-availability
Enables/disables dataset availability for purchase.

**Parameters:**
- `dataset-id`: Target dataset identifier

### Data Access

#### purchase-dataset-access
Purchases access rights to a genomic dataset.

**Parameters:**
- `dataset-id`: Target dataset identifier
- `research-purpose`: Description of intended research use (max 300 chars)

**Process:**
1. Validates marketplace status and dataset availability
2. Transfers payment to dataset owner (minus commission)
3. Transfers commission to platform owner
4. Grants access permissions
5. Updates user profiles and analytics

### Quality System

#### submit-dataset-review
Allows authorized researchers to review purchased datasets.

**Parameters:**
- `dataset-id`: Target dataset identifier
- `quality-rating`: Score from 1-5
- `review-content`: Detailed feedback (max 1,000 chars)

**Requirements:**
- Must have purchased access to the dataset
- Quality score must be within valid range (1-5)

### Administrative Functions

#### verify-user-institution
Platform owner function to verify user institutional affiliations.

**Parameters:**
- `user-address`: User's blockchain address

#### set-commission-rate
Updates the platform commission rate.

**Parameters:**
- `new-rate`: Commission percentage (max 25%)

#### toggle-marketplace-status
Enables/disables the entire marketplace.

#### verify-dataset-quality
Admin verification of dataset quality and authenticity.

**Parameters:**
- `dataset-id`: Target dataset identifier

### Query Functions

#### get-dataset-info
Retrieves complete dataset information.

#### get-user-profile
Returns user profile data including reputation and statistics.

#### has-dataset-access
Checks if a user has access to a specific dataset.

#### get-access-details
Returns detailed access grant information.

#### get-dataset-review
Retrieves review information for a dataset.

#### get-dataset-analytics
Returns analytics data including revenue and ratings.

#### get-platform-stats
Returns overall platform statistics and configuration.

## Error Codes

- **200**: Unauthorized access
- **201**: Dataset not found
- **202**: Insufficient permissions
- **203**: Payment too low
- **204**: Dataset ID already exists
- **205**: Invalid price
- **206**: Dataset unavailable
- **207**: Access already granted
- **208**: Invalid parameters
- **209**: Marketplace suspended
- **210**: Invalid quality score
- **211**: Review not authorized
- **212**: Invalid dataset ID
- **213**: Text length violation
- **214**: Invalid hash format
- **215**: Invalid wallet address

## Usage Examples

### Registering a Dataset

```clarity
(register-genomic-dataset
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    "https://genomic-storage.example.com/dataset/metadata"
    u50000
    "cancer-genomics"
    "tier-2"
    u1000
    "illumina-novaseq"
    "cancer-biomarker-discovery"
)
```

### Purchasing Dataset Access

```clarity
(purchase-dataset-access
    u1000
    "investigating-genetic-variants-in-breast-cancer"
)
```

### Submitting a Review

```clarity
(submit-dataset-review
    u1000
    u4
    "High-quality dataset with comprehensive metadata. Sample diversity could be improved."
)
```

## Security Considerations

1. **Data Privacy**: Raw genomic data never stored on-chain; only cryptographic hashes
2. **Access Control**: Multi-layered permission system with owner and admin roles
3. **Payment Security**: Atomic transactions prevent partial payment states
4. **Validation**: Comprehensive input validation for all user-supplied data
5. **Rate Limiting**: Built-in constraints on pricing and commission rates

## Integration Guidelines

### For Data Providers
1. Generate cryptographic hash of dataset
2. Upload metadata to decentralized storage (IPFS recommended)
3. Register dataset with appropriate pricing and categorization
4. Monitor purchase activity and reviews

### For Researchers
1. Browse available datasets using query functions
2. Purchase access for legitimate research purposes
3. Download data using off-chain mechanisms
4. Submit quality reviews to maintain ecosystem integrity

### For Platform Administrators
1. Monitor marketplace activity and user behavior
2. Verify institutional affiliations
3. Validate dataset quality and authenticity
4. Adjust commission rates based on market conditions