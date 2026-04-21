// deploy-timelock.js
const { ethers } = require("hardhat");

async function main() {
  // Replace these with your actual proposer and executor addresses
  const proposerAddresses = [
    "0xProposerAddress1",
    "0xProposerAddress2",
  ]; // e.g., governance multisig

  const executorAddresses = [
    "0xExecutorAddress1",
    "0xExecutorAddress2",
  ]; // addresses allowed to execute proposals

  const delaySeconds = 172800; // 48 hours

  // Validate addresses
  for (const addr of [...proposerAddresses, ...executorAddresses]) {
    if (!ethers.utils.isAddress(addr)) {
      throw new Error(`Invalid address: ${addr}`);
    }
  }

  // Get deployer wallet
  const [deployer] = await ethers.getSigners();

  console.log(`Deploying TimelockController with account: ${deployer.address}`);
  console.log(`Proposers: ${proposerAddresses}`);
  console.log(`Executors: ${executorAddresses}`);
  console.log(`Delay: ${delaySeconds} seconds`);

  // Deploy contract
  const TimelockFactory = await ethers.getContractFactory("TimelockController");
  const timelock = await TimelockFactory.deploy(delaySeconds, proposerAddresses, executorAddresses);

  await timelock.deployed();

  console.log(`Timelock deployed at: ${timelock.address}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });