
## Overview

The Job Referral Rewards Platform creates a transparent, trustless system where referrers earn cryptocurrency rewards when their recommended candidates are successfully hired. Employers post job openings with associated reward amounts, referrers submit candidate information, and upon successful hiring, rewards are automatically distributed.

## Core Features

### Job Posting Management
- Employers can create job postings with specific reward amounts
- Each job has a unique identifier, title, description, and status
- Jobs can be activated, paused, or closed based on hiring needs
- Reward pools are locked at posting creation to guarantee payment

### Referral Tracking
- Referrers submit candidate information linked to specific job postings
- Each referral is tracked with timestamps, status, and verification data
- Multiple referrals can be submitted per job by different users
- Prevents duplicate referrals for the same candidate-job combination

### Verification System
- Employers verify successful hires through on-chain transactions
- Multi-stage verification prevents fraudulent reward claims
- Verification includes candidate identification and hire confirmation
- Automated reward distribution upon successful verification

### Reward Distribution
- Tokens are automatically transferred upon hire verification
- Reward amounts are fixed at job posting creation
- Platform fee structure supports sustainable operations
- All distributions are recorded for transparency and audit

### Platform Administration
- Owner controls for fee adjustments and emergency functions
- Configurable platform fee percentage
- Withdrawal mechanisms for accumulated platform fees
- Statistics tracking for platform activity and performance

## Technical Architecture

### Data Structures

**Job Posting Map**
- Job ID (uint)
- Employer principal
- Job title (string-utf8)
- Job description (string-utf8)
- Reward amount (uint)
- Status (active/paused/closed)
- Creation block height
- Total referrals received

**Referral Map**
- Referral ID (uint)
- Job ID reference
- Referrer principal
- Candidate identifier
- Submission timestamp
- Verification status
- Reward claimed status
- Verification block height

**User Statistics**
- Total referrals submitted
- Successful hires count
- Total rewards earned
- Active referrals count

## Usage Flow

1. **Job Posting**: Employer calls `create-job-posting` with job details and reward amount
2. **Referral Submission**: Referrer calls `submit-referral` with job ID and candidate information
3. **Hire Verification**: Employer calls `verify-hire` when candidate is successfully hired
4. **Reward Distribution**: Tokens automatically transfer to referrer upon verification
5. **Statistics Update**: All relevant metrics update automatically

## Security Features

- Principal-based access control for all sensitive operations
- Double-spend prevention through referral status tracking
- Employer-only verification to prevent unauthorized reward claims
- Immutable referral records for dispute resolution
- Protected administrative functions

## Constants and Configuration

- Minimum reward amount: 1000 tokens
- Maximum job title length: 100 characters
- Maximum description length: 500 characters
- Platform fee: Configurable by owner
- Error codes: Comprehensive set for all failure scenarios

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new job-referral-rewards
cd job-referral-rewards
clarinet contract new job-referral-rewards
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Functions

### Public Functions
- `create-job-posting`: Create new job with reward pool
- `submit-referral`: Submit candidate referral for job
- `verify-hire`: Confirm successful hire and distribute reward
- `update-job-status`: Change job posting status
- `withdraw-platform-fees`: Owner withdraws accumulated fees
- `update-platform-fee`: Owner adjusts platform fee percentage

### Read-Only Functions
- `get-job-posting`: Retrieve job details by ID
- `get-referral`: Retrieve referral details by ID
- `get-user-stats`: Get referrer statistics
- `get-platform-stats`: Get overall platform metrics
- `calculate-reward-split`: Preview reward distribution

## Error Codes

- `u100`: Unauthorized access
- `u101`: Job not found
- `u102`: Referral not found
- `u103`: Invalid job status
- `u104`: Insufficient reward amount
- `u105`: Duplicate referral
- `u106`: Already verified
- `u107`: Invalid parameters
- `u108`: Transfer failed

## Future Enhancements

- Multi-token reward support
- Tiered reward structures based on role difficulty
- Reputation scoring for referrers
- Referral expiration mechanisms
- Dispute resolution system

## License

MIT License

## Contributing

Contributions welcome. Please submit pull requests with comprehensive tests.

## Support

For questions and support, please open an issue in the repository.
