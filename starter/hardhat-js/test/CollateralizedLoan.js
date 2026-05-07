const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("CollateralizedLoan Contract Tests", function () {
  let CollateralizedLoan;
  let loanContract;
  let owner;
  let borrower;
  let lender;

  beforeEach(async function () {
    [owner, borrower, lender] = await ethers.getSigners();
    
    CollateralizedLoan = await ethers.getContractFactory("CollateralizedLoan");
    loanContract = await CollateralizedLoan.deploy();
  });

  // Test Case 1: Deployment
  it("Should successfully deploy the contract and define an address", async function () {
    const contractAddress = await loanContract.getAddress();
    expect(contractAddress).to.not.be.undefined;
    expect(contractAddress).to.not.equal(ethers.ZeroAddress);
  });

  // Test Case 2: Requesting a Loan
  it("Should allow a borrower to deposit ETH as collateral and request a loan", async function () {
    const depositAmount = ethers.parseEther("1.0"); 
    const interestRate = 5; 
    const duration = 3600; 

    await expect(
      loanContract.connect(borrower).depositCollateralAndRequestLoan(interestRate, duration, { value: depositAmount })
    )
      .to.emit(loanContract, "LoanRequested") 
      .withArgs(0, borrower.address, depositAmount, depositAmount); // Checks for ID 0
      
    const loan = await loanContract.loans(0); // Checks for ID 0
    expect(loan.borrower).to.equal(borrower.address);
    expect(loan.collateralAmount).to.equal(depositAmount);
    expect(loan.isFunded).to.be.false;
  });

  // Test Case 3: Funding a Loan
  it("Should allow a lender to fund an active loan request", async function () {
    const depositAmount = ethers.parseEther("1.0");
    
    await loanContract.connect(borrower).depositCollateralAndRequestLoan(5, 3600, { value: depositAmount });

    await expect(
      loanContract.connect(lender).fundLoan(0, { value: depositAmount }) // Funds ID 0
    )
      .to.emit(loanContract, "LoanFunded") 
      .withArgs(0, lender.address, depositAmount); // Checks for ID 0
      
    const loan = await loanContract.loans(0); // Checks for ID 0
    expect(loan.isFunded).to.be.true;
    expect(loan.lender).to.equal(lender.address);
  });
});