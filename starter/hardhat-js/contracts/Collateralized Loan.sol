// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// Collateralized Loan Contract
contract CollateralizedLoan {
    // Define the structure of a loan
    struct Loan {
        address borrower;
        address lender;
        uint collateralAmount;
        uint loanAmount;
        uint interestRate; // Represented as a percentage (e.g., 5 for 5%)
        uint dueDate;
        bool isFunded;
        bool isRepaid;
    }

    // Create a mapping to manage the loans
    mapping(uint => Loan) public loans;
    uint public nextLoanId = 1; // Start IDs at 1

    // Events
    event LoanRequested(uint indexed loanId, address indexed borrower, uint collateralAmount, uint loanAmount);
    event LoanFunded(uint indexed loanId, address indexed lender, uint fundingAmount);
    event LoanRepaid(uint indexed loanId, address indexed borrower, uint repaymentAmount);
    event CollateralClaimed(uint indexed loanId, address indexed lender, uint collateralAmount);

    // Custom Modifiers
    modifier loanExists(uint _loanId) {
        require(loans[_loanId].borrower != address(0), "Loan does not exist");
        _;
    }

    modifier notFunded(uint _loanId) {
        require(!loans[_loanId].isFunded, "Loan is already funded");
        _;
    }

    // Function to deposit collateral and request a loan
    function depositCollateralAndRequestLoan(uint _interestRate, uint _duration) external payable {
        require(msg.value > 0, "Collateral must be greater than 0");
        
        // As per project instructions, collateral acts as the loan amount
        uint _loanAmount = msg.value; 

        // Create a new loan in the mapping
        loans[nextLoanId] = Loan({
            borrower: msg.sender,
            lender: address(0),
            collateralAmount: msg.value,
            loanAmount: _loanAmount,
            interestRate: _interestRate,
            dueDate: block.timestamp + _duration,
            isFunded: false,
            isRepaid: false
        });

        emit LoanRequested(nextLoanId, msg.sender, msg.value, _loanAmount);
        
        nextLoanId++; // Increment ID for the next loan
    }

    // Function to fund a loan
    function fundLoan(uint _loanId) external payable loanExists(_loanId) notFunded(_loanId) {
        Loan storage loan = loans[_loanId];
        
        require(msg.value == loan.loanAmount, "Must fund the exact loan amount");
        require(msg.sender != loan.borrower, "Borrower cannot fund their own loan");

        // Effects
        loan.lender = msg.sender;
        loan.isFunded = true;

        // Interactions
        payable(loan.borrower).transfer(msg.value);

        emit LoanFunded(_loanId, msg.sender, msg.value);
    }

    // Function to repay a loan
    function repayLoan(uint _loanId) external payable loanExists(_loanId) {
        Loan storage loan = loans[_loanId];
        
        require(loan.isFunded, "Loan is not funded yet");
        require(!loan.isRepaid, "Loan is already repaid");
        require(msg.sender == loan.borrower, "Only the borrower can repay the loan");
        require(block.timestamp <= loan.dueDate, "Loan is overdue");

        // Calculate repayment: Loan Amount + Simple Interest
        uint interest = (loan.loanAmount * loan.interestRate) / 100;
        uint repaymentAmount = loan.loanAmount + interest;

        require(msg.value == repaymentAmount, "Incorrect repayment amount");

        // Effects
        loan.isRepaid = true;

        // Interactions (Returning collateral to borrower, sending repayment to lender)
        payable(loan.lender).transfer(msg.value);
        payable(loan.borrower).transfer(loan.collateralAmount);

        emit LoanRepaid(_loanId, msg.sender, msg.value);
    }

    // Function to claim collateral on default
    function claimCollateral(uint _loanId) external loanExists(_loanId) {
        Loan storage loan = loans[_loanId];
        
        require(loan.isFunded, "Loan is not funded");
        require(!loan.isRepaid, "Loan has been repaid");
        require(msg.sender == loan.lender, "Only the lender can claim collateral");
        require(block.timestamp > loan.dueDate, "Loan is not yet overdue");

        // Effects
        loan.isRepaid = true; // Mark as resolved so collateral can't be claimed twice

        // Interactions
        payable(loan.lender).transfer(loan.collateralAmount);

        emit CollateralClaimed(_loanId, msg.sender, loan.collateralAmount);
    }
}