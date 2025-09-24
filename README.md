# Lucky Draw - Skill-based Lottery Smart Contract

A decentralized lottery system built on Stacks that combines chance with educational skill challenges. Participants answer educational questions to enter lottery rounds, with winners selected through a pseudo-random process.

## 🎯 Overview

Lucky Draw is a unique lottery contract that promotes learning while offering the excitement of winning prizes. Unlike traditional lotteries that rely purely on chance, participants must answer educational questions correctly to have a chance at winning, making it both entertaining and educational.

## ✨ Features

- **Skill-based Entry**: Participants must answer educational questions to enter
- **Multiple Categories**: Questions span Geography, Mathematics, Literature, Science, and History
- **Fair Prize Distribution**: 80% of prize pool goes to winner, 20% rolls over to next round
- **User Statistics**: Track participation history, correct answers, and total winnings
- **Owner Controls**: Contract owner can manage questions, start/end rounds, and set fees
- **Emergency Functions**: Safety mechanisms for contract management

## 📋 Contract Functions

### Read-Only Functions

#### `get-lottery-status()`
Returns current lottery status including:
- Active status
- Current round number
- Entry fee
- Prize pool amount
- Total participants

#### `get-round-info(round-id)`
Retrieves information about a specific lottery round:
- Question text
- Correct answer
- Start/end blocks
- Winner (if round completed)
- Total prize amount

#### `get-participant-info(round-id, participant)`
Gets participant's information for a specific round:
- Submitted answer
- Block when entry was made
- Whether answer was correct

#### `get-user-stats(user)`
Returns user's overall statistics:
- Total entries
- Correct answers count
- Total winnings

#### `get-question(question-id)`
Retrieves a specific question and its details.

### Public Functions

#### `add-question(question-id, question, answer, category)` 
*Owner Only*
- Adds new educational questions to the pool
- Parameters: question ID, question text, correct answer, category

#### `start-lottery(question-id, duration-blocks)`
*Owner Only*
- Starts a new lottery round
- Uses specified question and sets duration in blocks

#### `participate(answer)`
- Allows users to participate by submitting an answer
- Requires entry fee payment (default: 1 STX)
- Records answer and participation details

#### `end-lottery()`
*Owner Only*
- Ends current lottery round
- Selects winner using pseudo-random selection
- Distributes prizes (80% to winner, 20% rollover)

#### `set-entry-fee(new-fee)`
*Owner Only*
- Updates the entry fee for participation

#### `emergency-stop()`
*Owner Only*
- Emergency function to halt lottery operations

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Stacks blockchain and Clarity

### Installation

1. Clone the repository:
```bash
git clone <your-repo-url>
cd Lucky-Draw
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
npm install
npm test
```

### Deployment

1. Configure your deployment settings in `Clarinet.toml`
2. Deploy to testnet:
```bash
clarinet publish --testnet
```

## 🎮 How to Use

### For Contract Owner

1. **Add Questions**: Use `add-question()` to populate the question pool
2. **Start Round**: Call `start-lottery()` with a question ID and duration
3. **End Round**: Call `end-lottery()` after the round period expires

### For Participants

1. **Check Status**: Use `get-lottery-status()` to see if a round is active
2. **View Question**: Check the current round's question via `get-round-info()`
3. **Participate**: Submit your answer using `participate()`
4. **Check Results**: View round results and your stats after round ends

## 💰 Economics

- **Entry Fee**: Default 1 STX (1,000,000 microSTX)
- **Prize Distribution**: 
  - 80% to round winner
  - 20% rolls over to increase future prizes
- **Winner Selection**: Pseudo-random based on block height and round ID

## 🔧 Configuration

### Default Questions
The contract comes pre-loaded with sample questions:
1. "What is the capital of France?" (Geography)
2. "What is 2 + 2?" (Mathematics)  
3. "Who wrote Romeo and Juliet?" (Literature)
4. "What is the largest planet?" (Science)
5. "In what year did WWI end?" (History)

### Error Codes
- `u401`: Not authorized (owner-only functions)
- `u402`: Insufficient funds
- `u403`: Lottery not active
- `u404`: Already participated
- `u405`: Invalid answer/question
- `u406`: Lottery ended
- `u407`: No participants

## 🛡️ Security Features

- **Owner-only Controls**: Critical functions restricted to contract deployer
- **Participation Limits**: Users can only participate once per round
- **Time Bounds**: Rounds have defined start/end blocks
- **Fund Protection**: Entry fees safely held in contract until distribution

## 🧪 Testing

The contract includes comprehensive test coverage for:
- Question management
- Round lifecycle (start/participate/end)
- Winner selection mechanics
- Prize distribution
- User statistics tracking
- Error handling

Run tests with:
```bash
clarinet test
```

## 📝 Smart Contract Details

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **License**: MIT
- **Contract Size**: ~300 lines of code
- **Max Participants**: 100 per round

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## ⚠️ Disclaimers

- This is experimental software - use at your own risk
- Smart contracts are immutable once deployed - test thoroughly
- Prize distribution depends on participant count and entry fees
- Pseudo-random selection may have predictability limitations
