const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();

  console.log("👤 Deploying with account:", deployer.address);
  console.log("💰 Balance:", (await deployer.getBalance()).toString());

  const Crypkart = await ethers.getContractFactory("Crypkart");
  const crypkart = await Crypkart.deploy();
  await crypkart.waitForDeployment();

  console.log("✅ Contract deployed to:", await crypkart.getAddress());
}

main().catch((error) => {
  console.error("❌ Deployment failed:", error);
  process.exitCode = 1;
});
