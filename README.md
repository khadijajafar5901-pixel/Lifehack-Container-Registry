# Lifehack Container Registry

A smart contract system that manages container image registries and lifecycle operations on the Stacks blockchain using Clarity.

## Overview

Lifehack Container Registry is a decentralized container registry management system that tracks and manages container images ("hacks") with built-in lifecycle policies. The system provides two core functionalities:

1. **Morning Routine Image Management** - Tracks container images with snooze functionality
2. **Habit Garbage Collection** - Automatically manages and expires habits that haven't been maintained

## Architecture

The system consists of two independent smart contracts:

### 1. Morning-Routine-Image Contract
Manages container images with snooze tracking and routine management. Features include:
- Image registration and metadata storage
- Snooze counter tracking
- Pull statistics and usage monitoring
- Image status management (active/inactive)
- Owner-based access control

### 2. Habit-GC Contract
Implements aggressive garbage collection for habits with a 3-day expiration policy. Features include:
- Habit creation and tracking
- Automatic expiration after 3 days of inactivity
- Collection statistics and cleanup operations
- Activity refresh mechanism
- System-wide habit management

## Smart Contract Features

### Data Management
- Persistent storage using Clarity maps
- Sequential ID generation for entries
- Metadata tracking for all entities
- Owner verification and access control

### Lifecycle Operations
- Creation and registration
- Activity updates and refreshes
- Status queries and validation
- Cleanup and garbage collection
- Statistical reporting

## Use Cases

1. **Developer Workflows** - Track morning routine automation scripts
2. **Habit Formation** - Manage personal habits with automatic expiration
3. **Container Management** - Decentralized image registry operations
4. **Lifecycle Automation** - Built-in garbage collection for stale resources

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: Native STX operations
- **Data Structures**: Maps, variables, tuples
- **Access Control**: Owner-based permissions

## Contract Interactions

Each contract operates independently with no cross-contract calls:

- **Read Operations**: Public read-only functions for querying state
- **Write Operations**: Public functions for state modification
- **Administrative**: Owner-restricted management functions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd Lifehack-Container-Registry

# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Development

### Project Structure
```
Lifehack-Container-Registry/
├── contracts/
│   ├── morning-routine-image.clar
│   └── habit-gc.clar
├── tests/
├── settings/
├── Clarinet.toml
└── README.md
```

### Testing
Contracts include comprehensive test coverage for:
- Core functionality
- Edge cases
- Access control
- Data integrity
- Lifecycle operations

## Security Considerations

- Owner-only administrative functions
- Input validation on all public functions
- Safe arithmetic operations
- Proper error handling
- Access control enforcement

## Future Enhancements

- Multi-owner support
- Advanced filtering and search
- Integration with external oracles
- Cross-contract trait implementations
- Enhanced metadata schemas

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome! Please submit pull requests with:
- Clear descriptions
- Test coverage
- Documentation updates
- Following existing code patterns

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Note**: This system pulls prebuilt hacks you'll forget to run, with ENTRYPOINT='snooze' and aggressive habit collection after 3 days.
